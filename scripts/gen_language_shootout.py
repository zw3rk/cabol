#!/usr/bin/env python3
"""Generate the 12-language tabbed contract shootout & syntax explorer.

Reads the real bench sources under comparison/v3-bench/contracts/ and the
verified V3 metrics (after-o3.json, after-o1.json, external.json),
then writes one self-contained, zero-CDN page at docs/language-shootout.html
(works offline over file://). Deterministic: no timestamps; provenance is
taken from the metrics JSON env blocks. Fails loudly unless all
12 languages x 4 contracts have non-empty source and numeric metrics.

Usage:
    python3 scripts/gen_language_shootout.py [--out PATH]
"""

from __future__ import annotations

import argparse
import html
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUT_HTML = ROOT / "docs" / "language-shootout.html"
CONTRACTS_DIR = ROOT / "comparison" / "v3-bench" / "contracts"
WAVE4E = ROOT / "comparison" / "v3-bench" / "results" / "wave4e"

CONTRACT_ORDER = ["auction", "vesting", "escrow", "minting"]
CONTRACT_META = {
    "auction": {
        "title": "English Auction (CU-005)",
        "summary": "Bids refund the prior bidder; seller closes after the deadline.",
        "purpose": "SPENDING",
        "abi": "Datum Constr 0 [seller, policy, token, minBid, deadline, topBid]",
        "vectors": "30/30",
    },
    "vesting": {
        "title": "Vesting",
        "summary": "Beneficiary spends only after the deadline, once signed.",
        "purpose": "SPENDING",
        "abi": "Datum Constr 0 [beneficiary pkh28, deadline int]",
        "vectors": "9/9",
    },
    "escrow": {
        "title": "Escrow",
        "summary": "Release pays the seller, refund pays the buyer, per redeemer.",
        "purpose": "SPENDING",
        "abi": "Datum Constr 0 [buyer pkh28, seller pkh28, price int] · Redeemer Release|Refund",
        "vectors": "13/13",
    },
    "minting": {
        "title": "Minting Policy",
        "summary": "Owner-gated policy minting exactly one TKN with quantity 1.",
        "purpose": "MINTING",
        "abi": "No datum · owner-signed mint of {TKN: 1} under own policy",
        "vectors": "10/10",
    },
}

# Tab order: CABOL family first, then ecosystem (Pebble leads the ecosystem
# group). `path` is a template with {c} (contract key) and {C} (Capitalized).
LANGS = [
    {"key": "cabol", "name": "CABOL", "paradigm": "COBOL-85", "family": True,
     "path": "cabol/{c}.cabol"},
    {"key": "pascard", "name": "PasCard", "paradigm": "Wirthian Pascal", "family": True,
     "path": "pascard/{c}.pascard"},
    {"key": "adabasic", "name": "AdaBasic", "paradigm": "Structured BASIC", "family": True,
     "path": "adabasic/{c}.abas"},
    {"key": "cardalog", "name": "CardaLog", "paradigm": "Edinburgh Prolog", "family": True,
     "path": "cardalog/{c}.clog"},
    {"key": "karda", "name": "Karda", "paradigm": "APL / K3-K4", "family": True,
     "path": "karda/{c}.karda"},
    {"key": "pebble", "name": "Pebble 0.7.1", "paradigm": "TypeScript-like", "family": False,
     "path": "pebble/{c}.pebble"},
    {"key": "aiken", "name": "Aiken 1.1.24", "paradigm": "Gleam/Rust-like", "family": False,
     "path": "aiken/validators/{c}.ak"},
    {"key": "moist", "name": "Moist", "paradigm": "Lean 4", "family": False,
     "path": "moist/Contracts/{C}.lean"},
    {"key": "scalus", "name": "Scalus", "paradigm": "Scala 3", "family": False,
     "path": "scalus/src/main/scala/v3bench/{C}.scala"},
    {"key": "plinth", "name": "Plinth", "paradigm": "Haskell", "family": False,
     "path": "plinth/src/{C}.hs"},
    {"key": "plutarch", "name": "Plutarch", "paradigm": "Haskell · Plutarch DSL", "family": False,
     "path": "plutarch/src/{C}.hs"},
    {"key": "opshin", "name": "OpShin", "paradigm": "Python", "family": False,
     "path": "opshin/{c}.py"},
]
FAMILY_KEYS = {lang["key"] for lang in LANGS if lang["family"]}

# Per-contract compare defaults: contract -> (left, right).
COMPARE_DEFAULTS = {
    "auction": ("cardalog", "pebble"),
    "escrow": ("pascard", "pebble"),
    "vesting": ("pascard", "aiken"),
    "minting": ("karda", "scalus"),
}
# Single-view language kept when switching contracts before any interaction.
DEFAULT_LANG = "pascard"


def load_cells(name: str) -> tuple[dict, list[dict]]:
    path = WAVE4E / name
    if not path.is_file():
        raise FileNotFoundError(f"metrics file not found: {path}")
    doc = json.loads(path.read_text(encoding="utf-8"))
    return doc.get("env", {}), list(doc.get("cells") or [])


def summarize(cell: dict, params: dict) -> dict:
    """Mirror scripts/gen_benchmark_dashboard.py:summarize_cells.

    Fee Score = witness_bytes * txFeePerByte + first_mem * priceMemory
              + first_cpu * priceSteps   (first accept vector),
    with protocol parameters read from the JSON env block.
    """
    results = cell.get("results") or []
    accepts = [r for r in results
               if r.get("expected") == "accept" and r.get("ok") and r.get("cpu") is not None]
    first = accepts[0] if accepts else None
    first_cpu = first["cpu"] if first else None
    first_mem = first["memory"] if first else None
    wit_b = cell.get("witness_bytes")
    fee = None
    if wit_b is not None and first_cpu is not None and first_mem is not None:
        fee = round(wit_b * float(params["txFeePerByte"])
                    + first_mem * float(params["priceMemory"])
                    + first_cpu * float(params["priceSteps"]))
    return {
        "status": cell.get("status", "unknown"),
        "flat_bytes": cell.get("flat_bytes"),
        "witness_bytes": wit_b,
        "first_cpu": first_cpu,
        "first_mem": first_mem,
        "fee_lovelace": fee,
        "matched": sum(1 for r in results if r.get("ok")),
        "total": len(results),
    }


def index_cells(cells: list[dict]) -> dict[tuple[str, str], dict]:
    return {(c.get("lang"), c.get("workload")): c for c in cells if c.get("lang")}


def collect_data() -> dict:
    env_o3, cells_o3 = load_cells("after-o3.json")
    env_o1, cells_o1 = load_cells("after-o1.json")
    env_o3u, cells_o3u = load_cells("after-o3-unchecked.json")
    env_ext, cells_ext = load_cells("external.json")
    params = env_o3.get("params") or {}
    for label, env in (("after-o1", env_o1), ("after-o3-unchecked", env_o3u), ("external", env_ext)):
        other = env.get("params") or {}
        # The recorded path spelling (absolute vs repo-relative) is not a
        # protocol difference; every fee-relevant value must still match.
        keys = ("sha256", "priceMemory", "priceSteps", "txFeePerByte",
                "minFeeRefScriptCostPerByte")
        if {k: other.get(k) for k in keys} != {k: params.get(k) for k in keys}:
            raise ValueError(f"protocol params differ in {label}.json")
    if env_o3u.get("opt_level") != 3 or env_o3u.get("check_mode") != "unchecked":
        raise ValueError("after-o3-unchecked.json: expected opt_level 3 with check_mode=unchecked")
    if env_o3u.get("pluc_sha256") != env_o3.get("pluc_sha256"):
        raise ValueError("evaluator differs between after-o3 and after-o3-unchecked")
    by_o3, by_o1, by_ext = index_cells(cells_o3), index_cells(cells_o1), index_cells(cells_ext)
    by_o3u = index_cells(cells_o3u)

    data: dict = {
        "contracts": {c: CONTRACT_META[c] for c in CONTRACT_ORDER},
        "langs": [{k: lang[k] for k in ("key", "name", "paradigm", "family")} for lang in LANGS],
        "compareDefaults": COMPARE_DEFAULTS,
        "defaultLang": DEFAULT_LANG,
        "cells": {},  # contract -> lang -> cell payload (headline metrics)
        "provenance": {
            "o3_git_head": env_o3.get("compiler_revision") or env_o3.get("git_head", ""),
            "o3u_git_head": env_o3u.get("compiler_revision") or env_o3u.get("git_head", ""),
            "o1_git_head": env_o1.get("compiler_revision") or env_o1.get("git_head", ""),
            "external_git_head": env_ext.get("git_head", ""),
            "refresh_base": env_ext["refresh"]["base_git_head"],
            "pluc_version": env_o3.get("pluc_version", ""),
            "params": params,
        },
    }
    problems: list[str] = []
    for lang in LANGS:
        key = lang["key"]
        for contract in CONTRACT_ORDER:
            rel = lang["path"].format(c=contract, C=contract.capitalize())
            src_path = CONTRACTS_DIR / rel
            if not src_path.is_file():
                problems.append(f"{key}/{contract}: missing source {src_path}")
                continue
            source = src_path.read_text(encoding="utf-8")
            if lang["family"]:
                cell, src_label = by_o3.get((key, contract)), "after-o3.json (-O3)"
                cell_o1 = by_o1.get((key, contract))
                cell_o3u = by_o3u.get((key, contract))
                if cell_o3u is None:
                    problems.append(f"{key}/{contract}: no metrics cell in after-o3-unchecked.json")
                    continue
            else:
                cell, src_label = by_ext.get((key, contract)), "external.json"
                cell_o1 = None
                cell_o3u = None
            if cell is None:
                problems.append(f"{key}/{contract}: no metrics cell in {src_label}")
                continue
            m = summarize(cell, params)
            for field in ("flat_bytes", "first_cpu", "first_mem", "fee_lovelace"):
                if not isinstance(m[field], (int, float)):
                    problems.append(f"{key}/{contract}: metric {field} is {m[field]!r}")
            if not source.strip():
                problems.append(f"{key}/{contract}: empty source {rel}")
            payload = {
                "path": f"{src_path.relative_to(ROOT)}",
                "rel_path": rel,
                "source": source,
                "loc": len(source.splitlines()),
                "metrics_source": src_label,
                **m,
            }
            if cell_o1 is not None:
                o1 = summarize(cell_o1, params)
                payload["o1"] = {k: o1[k] for k in
                                 ("flat_bytes", "first_cpu", "first_mem", "fee_lovelace",
                                  "matched", "total")}
            if cell_o3u is not None:
                o3u = summarize(cell_o3u, params)
                for field in ("flat_bytes", "first_cpu", "first_mem", "fee_lovelace"):
                    if not isinstance(o3u[field], (int, float)):
                        problems.append(f"{key}/{contract}: unchecked metric {field} is {o3u[field]!r}")
                payload["unchecked"] = {k: o3u[k] for k in
                                        ("flat_bytes", "first_cpu", "first_mem", "fee_lovelace",
                                         "matched", "total")}
            data["cells"].setdefault(contract, {})[key] = payload
    n = sum(len(v) for v in data["cells"].values())
    if problems:
        raise ValueError("incomplete shootout data:\n  " + "\n  ".join(problems))
    if n != 48:
        raise ValueError(f"expected 48 cells, built {n}")
    return data


HTML_TEMPLATE = r"""<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1.0">
<title>CABOL Language Shootout — 12 Plutus V3 Compilers × 4 Contracts</title>
<style>
  :root {
    --bg: #0d1117; --surface: #161b22; --surface-2: #1f2631; --code-bg: #0b0f15;
    --border: #30363d; --text: #e6edf3; --muted: #8b949e; --accent: #58a6ff;
    --green: #3fb950; --green-bg: rgba(63,185,80,0.14); --red: #f85149;
    --red-bg: rgba(248,81,73,0.14); --amber: #d29922; --amber-bg: rgba(210,153,34,0.15);
    --cyan: #39c5cf; --orange: #ffa657; --purple: #bc8cff;
    --mono: ui-monospace, SFMono-Regular, Menlo, Monaco, Consolas, "Liberation Mono", monospace;
    --sans: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, Helvetica, Arial, sans-serif;
  }
  * { box-sizing: border-box; }
  body { margin: 0; background: var(--bg); color: var(--text); font-family: var(--sans); line-height: 1.55; }
  .wrap { max-width: 1320px; margin: 0 auto; padding: 0 24px 72px; }
  nav { position: sticky; top: 0; z-index: 50; background: rgba(13,17,23,0.94); border-bottom: 1px solid var(--border); }
  .nav-inner { max-width: 1320px; margin: 0 auto; padding: 12px 24px; display: flex; align-items: center; justify-content: space-between; gap: 16px; flex-wrap: wrap; }
  .brand { font-weight: 700; color: var(--text); text-decoration: none; font-size: 0.95rem; }
  .brand span { color: var(--accent); }
  .nav-links { display: flex; gap: 18px; flex-wrap: wrap; }
  .nav-links a { color: var(--muted); text-decoration: none; font-size: 0.86rem; font-weight: 500; }
  .nav-links a:hover { color: var(--text); }
  header.hero { padding: 40px 0 8px; }
  h1 { margin: 0 0 8px; font-size: clamp(1.7rem, 3.2vw, 2.5rem); letter-spacing: -0.02em; line-height: 1.15; }
  .subtitle { color: var(--muted); font-size: 0.98rem; margin: 0; max-width: 900px; }
  .kpis { display: grid; grid-template-columns: repeat(auto-fit, minmax(220px, 1fr)); gap: 14px; margin: 22px 0 26px; }
  .kpi { background: var(--surface); border: 1px solid var(--border); border-radius: 12px; padding: 16px 18px; }
  .kpi-lbl { font-size: 0.76rem; text-transform: uppercase; letter-spacing: 0.06em; color: var(--muted); }
  .kpi-val { font-size: 1.7rem; font-weight: 700; margin: 4px 0; font-variant-numeric: tabular-nums; }
  .kpi-sub { font-size: 0.82rem; color: var(--muted); }
  .card { background: var(--surface); border: 1px solid var(--border); border-radius: 12px; padding: 20px 22px; margin-bottom: 20px; }
  .card-head { display: flex; justify-content: space-between; align-items: center; flex-wrap: wrap; gap: 12px; margin-bottom: 14px; }
  .card-head h2 { margin: 0; font-size: 1.22rem; }
  .sub { color: var(--muted); font-size: 0.88rem; margin: 0 0 14px; }
  .btn { background: var(--surface-2); color: var(--muted); border: 1px solid var(--border); padding: 6px 12px; border-radius: 8px; cursor: pointer; font-size: 0.83rem; font-weight: 600; font-family: var(--sans); }
  .btn:hover { color: var(--text); border-color: var(--accent); }
  .btn.active { background: rgba(88,166,255,0.16); color: var(--text); border-color: var(--accent); }
  .btn:focus-visible, .tab:focus-visible, .crow:focus-visible, select:focus-visible, a:focus-visible { outline: 2px solid var(--accent); outline-offset: 2px; }
  select { background: var(--surface-2); color: var(--text); border: 1px solid var(--border); border-radius: 8px; padding: 6px 8px; font-size: 0.85rem; font-family: var(--sans); cursor: pointer; }
  .controls { display: flex; gap: 8px; flex-wrap: wrap; align-items: center; }
  .controls label { font-size: 0.82rem; color: var(--muted); font-weight: 600; }
  /* contract pills */
  .contract-bar { display: grid; grid-template-columns: repeat(auto-fit, minmax(250px, 1fr)); gap: 12px; margin-bottom: 6px; }
  .cpill { text-align: left; background: var(--surface-2); color: var(--text); border: 1px solid var(--border); border-radius: 10px; padding: 13px 15px; cursor: pointer; font-family: var(--sans); width: 100%; }
  .cpill:hover { border-color: var(--accent); }
  .cpill.active { border-color: var(--accent); background: rgba(88,166,255,0.13); }
  .cpill-title { font-weight: 700; font-size: 0.98rem; display: flex; justify-content: space-between; gap: 8px; align-items: baseline; }
  .cpill-sum { color: var(--muted); font-size: 0.84rem; margin: 5px 0 7px; }
  .cpill-meta { font-family: var(--mono); font-size: 0.72rem; color: var(--muted); display: flex; flex-wrap: wrap; gap: 6px; align-items: center; }
  .vec-badge { background: var(--green-bg); color: var(--green); padding: 1px 8px; border-radius: 999px; font-family: var(--mono); font-size: 0.72rem; font-weight: 700; white-space: nowrap; }
  .purpose-badge { background: rgba(88,166,255,0.13); color: var(--accent); padding: 1px 8px; border-radius: 999px; font-family: var(--mono); font-size: 0.72rem; font-weight: 700; }
  /* leaderboard */
  .table-wrap { overflow-x: auto; border: 1px solid var(--border); border-radius: 10px; }
  table { width: 100%; border-collapse: collapse; font-size: 0.86rem; min-width: 860px; }
  th, td { padding: 9px 12px; text-align: left; border-bottom: 1px solid var(--border); }
  th { background: var(--surface-2); font-size: 0.74rem; text-transform: uppercase; letter-spacing: 0.05em; color: var(--muted); }
  tr:last-child td { border-bottom: none; }
  td.num, th.num { text-align: right; font-family: var(--mono); font-variant-numeric: tabular-nums; white-space: nowrap; }
  .crow { cursor: pointer; }
  .crow:hover td { background: rgba(88,166,255,0.06); }
  .crow.selected td { background: rgba(88,166,255,0.13); }
  .crow.selected td:first-child { box-shadow: inset 3px 0 0 var(--accent); }
  .lname { font-weight: 700; } .lpara { color: var(--muted); font-size: 0.76rem; font-weight: 400; margin-left: 6px; }
  .rank1 { color: var(--green); font-weight: 700; }
  .fam-pill { padding: 1px 8px; border-radius: 999px; font-family: var(--mono); font-size: 0.7rem; font-weight: 700; white-space: nowrap; }
  .fam-yes { background: var(--green-bg); color: var(--green); } .fam-no { background: rgba(139,148,158,0.16); color: var(--muted); }
  .fee-best { color: var(--green); font-weight: 700; }
  /* language tabs */
  .tab-groups { display: flex; flex-direction: column; gap: 8px; margin-bottom: 14px; }
  .tab-group { display: flex; gap: 8px; flex-wrap: wrap; align-items: stretch; }
  .group-lbl { font-size: 0.72rem; font-weight: 700; letter-spacing: 0.06em; text-transform: uppercase; color: var(--muted); padding-top: 10px; min-width: 118px; }
  .tab { background: var(--surface-2); color: var(--muted); border: 1px solid var(--border); border-radius: 9px; padding: 7px 11px; cursor: pointer; font-family: var(--sans); text-align: left; }
  .tab:hover { color: var(--text); border-color: var(--accent); }
  .tab.active { background: rgba(88,166,255,0.16); color: var(--text); border-color: var(--accent); }
  .tab-name { font-weight: 700; font-size: 0.88rem; white-space: nowrap; }
  .tab-para { font-size: 0.72rem; color: var(--muted); white-space: nowrap; }
  .tab-rank { font-family: var(--mono); font-size: 0.7rem; font-weight: 700; color: var(--accent); background: rgba(88,166,255,0.13); border-radius: 999px; padding: 0 7px; margin-left: 6px; vertical-align: 2px; }
  .tab-rank.r1 { color: var(--green); background: var(--green-bg); }
  /* panes */
  .panes { display: grid; gap: 16px; } .panes.compare { grid-template-columns: 1fr 1fr; }
  @media (max-width: 1080px) { .panes.compare { grid-template-columns: 1fr; } }
  .pane { border: 1px solid var(--border); border-radius: 10px; overflow: hidden; background: var(--code-bg); min-width: 0; }
  .pane-head { background: var(--surface-2); padding: 12px 14px; border-bottom: 1px solid var(--border); }
  .pane-title { display: flex; align-items: center; gap: 8px; flex-wrap: wrap; }
  .pane-title .tname { font-weight: 700; font-size: 1rem; }
  .pane-title .tpara { color: var(--muted); font-size: 0.8rem; }
  .metric-strip { display: grid; grid-template-columns: repeat(auto-fit, minmax(108px, 1fr)); gap: 8px; margin-top: 10px; }
  .metric { background: var(--code-bg); border: 1px solid var(--border); border-radius: 8px; padding: 7px 10px; min-width: 0; }
  .metric-lbl { font-size: 0.68rem; text-transform: uppercase; letter-spacing: 0.05em; color: var(--muted); }
  .metric-val { font-family: var(--mono); font-size: 0.92rem; font-weight: 700; font-variant-numeric: tabular-nums; white-space: nowrap; overflow: hidden; text-overflow: ellipsis; }
  .pane-path { font-family: var(--mono); font-size: 0.72rem; color: var(--muted); margin-top: 9px; word-break: break-all; }
  .pane-o1 { font-family: var(--mono); font-size: 0.74rem; color: var(--muted); margin-top: 4px; }
  .pane-actions { display: flex; gap: 8px; margin-left: auto; }
  pre.code { margin: 0; padding: 14px 16px; overflow: auto; max-height: 640px; font-family: var(--mono); font-size: 0.8rem; line-height: 1.55; }
  pre.code code { font-family: var(--mono); }
  .cl { display: flex; } .cl:hover { background: rgba(88,166,255,0.05); }
  .ln { user-select: none; text-align: right; min-width: 3.2ch; padding-right: 14px; color: #5b6672; flex: none; }
  .lc { white-space: pre; }
  .tok-cmt { color: #8b949e; font-style: italic; } .tok-kw { color: #ff7b72; font-weight: 600; }
  .tok-ty { color: #ffa657; } .tok-fn { color: #d2a8ff; } .tok-str { color: #a5d6ff; }
  .tok-sym { color: #79c0ff; } .tok-num { color: #79c0ff; } .tok-op { color: #7ee787; }
  .delta-bar { display: flex; gap: 8px; flex-wrap: wrap; align-items: center; background: var(--code-bg); border: 1px solid var(--border); border-radius: 10px; padding: 10px 14px; margin-bottom: 14px; font-size: 0.82rem; }
  .delta-bar .dlabel { color: var(--muted); font-weight: 600; }
  .dbadge { font-family: var(--mono); font-size: 0.76rem; font-weight: 700; padding: 2px 9px; border-radius: 999px; white-space: nowrap; }
  .dbadge.good { background: var(--green-bg); color: var(--green); } .dbadge.bad { background: var(--red-bg); color: var(--red); } .dbadge.flat { background: rgba(139,148,158,0.16); color: var(--muted); }
  .hint { color: var(--muted); font-size: 0.8rem; margin-top: 12px; } .hint code { font-family: var(--mono); color: var(--accent); }
  footer { margin-top: 28px; padding-top: 16px; border-top: 1px solid var(--border); color: var(--muted); font-size: 0.82rem; }
  footer code { font-family: var(--mono); } .hidden { display: none !important; }
</style>
</head>
<body>
<nav><div class="nav-inner">
  <a class="brand" href="#auction/pascard">CABOL <span>Language Shootout</span></a>
  <div class="nav-links">
    <a href="benchmark-dashboard.html">Benchmark Dashboard</a>
    <a href="v0.2.0-language-changes.html">v0.2.0 Language Changes</a>
  </div>
</div></nav>
<div class="wrap">
  <header class="hero">
    <h1>12 compilers. 4 contracts. One wire format.</h1>
    <p class="subtitle">Every Plutus V3 implementation below compiles the same contract to the same shared wire vectors. Headline metrics are pinned-<code>pluc</code> execution: the CABOL family at checked <code>-O3</code> (with <code>-O1</code> and <code>O3 --unchecked</code> shown per pane), the seven ecosystem compilers from the verified external runs. Fee Score uses the first accept vector, exactly as in the benchmark dashboard.</p>
  </header>
  <div class="kpis">
    <div class="kpi"><div class="kpi-lbl">Compilers</div><div class="kpi-val">12</div><div class="kpi-sub">5 CABOL family + 7 ecosystem</div></div>
    <div class="kpi"><div class="kpi-lbl">Production contracts</div><div class="kpi-val">4</div><div class="kpi-sub">Auction · Vesting · Escrow · Minting</div></div>
    <div class="kpi"><div class="kpi-lbl">Shared Plutus V3 wire vectors</div><div class="kpi-val">62/62</div><div class="kpi-sub">30 auction + 9 vesting + 13 escrow + 10 minting</div></div>
    <div class="kpi"><div class="kpi-lbl">CABOL family verification</div><div class="kpi-val">-O3 &amp; -O1</div><div class="kpi-sub">All 5 CABOL-family compilers verified at -O3 &amp; -O1</div></div>
  </div>
  <div class="card">
    <div class="card-head"><h2>Contract</h2><span class="sub" style="margin:0">Same TxOut vectors for every compiler.</span></div>
    <div class="contract-bar" id="contract-bar" role="tablist" aria-label="Contract"></div>
  </div>
__TOP30_SECTION__
__LEADERBOARD_SECTION__
__VIEWER_SECTION__
  <p class="hint">Keyboard: <code>←</code>/<code>→</code> cycle languages · <code>1</code>–<code>9</code> jump to a tab · views are linkable, e.g. <code>#auction/pascard</code> or <code>#auction/cardalog+pebble</code>.</p>
  <footer id="provenance"></footer>
</div>
<noscript><p style="padding:16px 24px">This explorer needs JavaScript to switch contracts and highlight source. All data is embedded locally; no network is used.</p></noscript>
<script>
"use strict";
const DATA = __DATA_JSON__;
__APP_JS__
</script>
</body>
</html>
"""

LEADERBOARD_SECTION = """
  <div class="card">
    <div class="card-head"><h2>Leaderboard — <span id="lb-contract"></span></h2><span class="sub" style="margin:0">Ranked by Fee Score (lovelace) · click a row to open its source</span></div>
    <p class="sub">CPU, Memory and Fee use the first accept vector (pinned <code>pluc</code>). CABOL family headline is checked <code>-O3</code>; <code>-O1</code> and <code>O3 --unchecked</code> metrics are shown in each pane, with the <code>--unchecked</code> fee alongside in this table. Ecosystem figures are from the verified external runs.</p>
    <div class="table-wrap"><table>
      <thead><tr><th>#</th><th>Compiler</th><th>Group</th><th class="num">Flat</th><th class="num">CPU (1st accept)</th><th class="num">Memory</th><th class="num">Fee Score</th><th class="num">Fee O3 (--unchecked)</th><th class="num">LOC</th><th class="num">Verdicts</th></tr></thead>
      <tbody id="leaderboard-body"></tbody>
    </table></div>
  </div>
"""

VIEWER_SECTION = """
  <div class="card" id="viewer-card">
    <div class="card-head">
      <h2>Syntax Explorer</h2>
      <div class="controls">
        <button class="btn" id="mode-single" type="button">Single</button>
        <button class="btn" id="mode-compare" type="button">Compare</button>
        <span id="compare-controls" class="controls hidden">
          <label for="sel-left">Left</label><select id="sel-left"></select>
          <button class="btn" id="btn-swap" type="button" title="Swap panes">Swap</button>
          <label for="sel-right">Right</label><select id="sel-right"></select>
        </span>
        <button class="btn active" id="toggle-lines" type="button" aria-pressed="true">Line numbers</button>
      </div>
    </div>
    <div class="tab-groups" id="tab-groups"></div>
    <div class="delta-bar hidden" id="delta-bar"></div>
    <div class="panes" id="panes"></div>
    <p class="sub" style="margin-top:12px">Moist, Plinth, Plutarch and Scalus each keep shared helpers in a separate <code>Common</code> module in the repo; the pane shows the contract module itself, at the exact path below.</p>
  </div>
"""
APP_JS = r"""
const $ = (s) => document.querySelector(s);
const langByKey = Object.fromEntries(DATA.langs.map(l => [l.key, l]));
const langOrder = DATA.langs.map(l => l.key);
const contractOrder = Object.keys(DATA.contracts);
const fmtInt = (n) => n == null ? "—" : Number(n).toLocaleString("en-US");
const fmtCpu = (n) => n == null ? "—" : (n / 1e6).toFixed(2) + "M";

const esc = s => s.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;");
const wrap = (cls, s) => `<span class="tok-${cls}">${esc(s)}</span>`;
function highlight(text, rules) {
  const compiled = rules.map(([cls, re, fl]) => [cls, new RegExp(re.source, (fl || "") + "y")]);
  let out = "", i = 0;
  while (i < text.length) {
    let hit = null;
    for (const [cls, re] of compiled) {
      re.lastIndex = i;
      const m = re.exec(text);
      if (m && m.index === i && m[0].length > 0) { hit = [cls, m[0]]; break; }
    }
    if (hit) { out += wrap(hit[0], hit[1]); i += hit[1].length; }
    else { out += esc(text[i]); i++; }
  }
  return out;
}
function withLines(html) {
  const lines = []; let stack = [], cur = "";
  const re = /<span[^>]*>|<\/span>|[^<]+/g; let m;
  while ((m = re.exec(html)) !== null) {
    const t = m[0];
    if (t.startsWith("<span")) { stack.push(t); cur += t; }
    else if (t === "</span>") { stack.pop(); cur += t; }
    else {
      const segs = t.split("\n");
      for (let k = 0; k < segs.length; k++) {
        if (k > 0) {
          for (let s = 0; s < stack.length; s++) cur += "</span>";
          cur += "\n"; lines.push(cur); cur = "";
          for (const o of stack) cur += o;
        }
        cur += segs[k];
      }
    }
  }
  lines.push(cur);
  return lines.map((ln, ix) =>
    `<span class="cl"><span class="ln">${ix + 1}</span><span class="lc">${ln || " "}</span></span>`).join("");
}
const haskellRules = [
  ["cmt", /\{-[\s\S]*?-\}|--[^\n]*/],
  ["str", /"(?:\\"|[^"])*"/],
  ["kw", /\b(?:module|import|where|data|type|newtype|class|instance|deriving|case|of|let|in|do|if|then|else|return|qualified|hiding|stock|anyclass|via)\b/],
  ["ty", /\b[A-Z][A-Za-z0-9_]*(?:\.[A-Z][A-Za-z0-9_]*)*\b/],
  ["fn", /\b[a-z][A-Za-z0-9_']*(?=\s*\()/],
  ["op", /<-|->|=>|::|>=|<=|==|&&|\|\||\$|[=+\-*\/\%<>|:.,()\[\]{}]/],
  ["num", /\b\d+\b/]
];
const GRAMMARS = {
  cabol: [
    ["cmt", /(?:^|\n)[ \t]*\*[^\n]*/, "m"],
    ["str", /\bx?"[^"\n]*"/, "i"],
    ["kw", /\b(?:IDENTIFICATION|DIVISION|CONTRACT-ID|AUTHOR|DATE-WRITTEN|SCRIPT-PURPOSE|ENVIRONMENT|CONFIGURATION|SECTION|COMPILER-TARGET|DATA|LINKAGE|PROCEDURE|WORKING-STORAGE|MINTING-POLICY-OF|PIC|VALUE|USAGE|EVALUATE|MATCHING|WHEN|OTHER|END-EVALUATE|END-IF|END|IF|ELSE|CALL|USING|RETURNING|VALIDATE|ACCEPT|REJECT|BECAUSE|PERFORM|MOVE|COMPUTE|DISPLAY|STOP|OF|IS|NOT|EQUAL|LESS|THAN|GREATER|AND|OR|CONSTR|TAG)\b/, "i"],
    ["ty", /\b(?:SPENDING|MINTING|CARDANO-UPLC-V3|COMP-5)\b/, "i"],
    ["fn", /\b(?:value-paid-to-pubkey|count-mint-assets-under-policy|value-of-mint-asset)\b/, "i"],
    ["sym", /\b[A-Z][A-Z0-9]*(?:-[A-Z0-9]+)+\b/, "i"],
    ["op", /:=|>=|<=|<>|[=+*\/]/],
    ["num", /\b\d+\b/]
  ],
  pascard: [
    ["cmt", /\{[\s\S]*?\}|\([\*][\s\S]*?\*\)/],
    ["str", /'(?:''|[^'])*'/],
    ["kw", /\b(?:program|uses|plutus|params|const|type|record|constr|var|function|procedure|begin|end|for|in|do|if|then|else|case|of|as|require|accept|and|or|not|div|mod|nil|array|variant)\b/, "i"],
    ["ty", /\bT[A-Z][A-Za-z0-9]*\b|\b(?:PlutusV3|ScriptContext|Integer|Boolean)\b/],
    ["fn", /\b[A-Za-z][A-Za-z0-9_]*(?=\s*\()/],
    ["op", /:=|<=|>=|<>|[=+\-*\/]/],
    ["num", /\b\d+\b/]
  ],
  adabasic: [
    ["cmt", /'[^\n]*/],
    ["str", /"(?:""|[^"])*"/],
    ["kw", /\b(?:CONTRACT|TARGET|TYPE|CONSTR|CHOICE|CASE|VALIDATOR|SPENDING|MINTING|CERTIFYING|REWARDING|VOTING|PROPOSING|PARAMETER|FUNCTION|SUB|END|DIM|AS|LIST|OF|MAX|FOR|EACH|IN|IF|THEN|ELSE|NEXT|RETURN|SELECT|REQUIRE|ACCEPT|REJECT|AND|OR|NOT|CONST|ENUM|LET)\b/, "i"],
    ["ty", /\b[A-Z][A-Za-z0-9]*(?:\.[A-Z][A-Za-z0-9]*)+\b|\b(?:PaymentKeyHash|PosixTime|Lovelace|Integer|Boolean|ByteArray)\b/, "i"],
    ["fn", /\b[A-Za-z][A-Za-z0-9_]*(?=\s*\()/],
    ["op", /<=|>=|<>|[=+\-*\/]/],
    ["num", /\b\d+\b/]
  ],
  cardalog: [
    ["cmt", /%[^\n]*/],
    ["str", /'(?:\\'|[^'])*'/],
    ["kw", /:-|\b(?:module|use_module|plutus|export_validator|traversal_bound|predicate|argument|determinism|data|constr|is|mode|semidet|det)\b/],
    ["ty", /\b(?:pkh|integer|bid|payment_key_hash|posix_time|bytes28|cardano_plutus_v3)\b/],
    ["fn", /\b[a-z][a-z0-9_]*(?=\s*\()/],
    ["sym", /\b[A-Z_][A-Za-z0-9_]*\b/],
    ["op", /->|\\\+|>=|=<|=:=|=\\=|[=<>+\-*\/]/],
    ["num", /\b\d+\b/]
  ],
  karda: [
    ["cmt", /(?:^|\n)[ \t]*\/ [^\n]*/, "m"],
    ["str", /"(?:\\"|[^"])*"/],
    ["sym", /`[A-Za-z0-9_]+/],
    ["kw", /\b(?:imports|require)\b/],
    ["ty", /\b(?:PlutusV3|Spending|Minting|Bid|Datum|OptBid|Action|Escrow|Vesting)\b/],
    ["fn", /\b[a-z][A-Za-z0-9_]*(?=\s*[\[:(])/],
    ["op", /\+?\/|\$|[!@?#~&*$,:;+\-*\%<>=.\[\]{}()]/],
    ["num", /\b\d+b?\b/]
  ],
  pebble: [
    ["cmt", /\/\/[^\n]*|\/[\*][\s\S]*?\*\//],
    ["str", /"(?:\\"|[^"])*"|'[^'\n]*'/],
    ["kw", /\b(?:export|function|const|let|var|if|else|for|of|in|return|struct|boolean|void|as|assert|switch|case|break|new|type)\b/],
    ["ty", /\b[A-Z][A-Za-z0-9]*\b/],
    ["fn", /\b[a-z][A-Za-z0-9_]*(?=\s*\()/],
    ["op", /===|!==|==|!=|>=|<=|&&|\|\||=>|:=|[=+\-*\/\%<>!&|?:.]/],
    ["num", /\b\d+\b/]
  ],
  aiken: [
    ["cmt", /\/\/[^\n]*/],
    ["str", /#"(?:\\"|[^"])*"|"(?:\\"|[^"])*"/],
    ["kw", /\b(?:use|pub|type|validator|spend|mint|certify|reward|vote|propose|when|match|let|expect|if|else|is|todo|error|as|assert|opaque|const)\b/],
    ["ty", /\b[A-Z][A-Za-z0-9_]*(?:\.[A-Z][A-Za-z0-9_]*)*\b/],
    ["fn", /\b[a-z][A-Za-z0-9_]*(?=\s*\.)|\b[a-z][A-Za-z0-9_]*(?=\s*\()/],
    ["op", /==|!=|>=|<=|&&|\|\||->|[=+\-*\/\%<>!?:.]/],
    ["num", /\b\d+\b/]
  ],
  moist: [
    ["cmt", /\/-[\s\S]*?-\/|--[^\n]*/],
    ["str", /"(?:\\"|[^"])*"/],
    ["fn", /@\[[^\]]*\]/],
    ["kw", /\b(?:import|namespace|open|section|end|noncomputable|def|structure|where|match|let|in|if|then|else|abbrev|instance|class|extends|deriving)\b/],
    ["ty", /\b[A-Z][A-Za-z0-9_]*(?:\.[A-Z][A-Za-z0-9_]*)*\b/],
    ["fn", /\b[a-z][A-Za-z0-9_']*(?=\s*\()/],
    ["op", /=>|:=|==|!=|>=|<=|&&|\|\||\|>|[=+\-*\/\%<>|:.,]/],
    ["num", /\b\d+\b/]
  ],
  scalus: [
    ["cmt", /\/\/[^\n]*|\/[\*][\s\S]*?\*\//],
    ["str", /"(?:\\"|[^"])*"/],
    ["fn", /@[A-Za-z][A-Za-z0-9_]*/],
    ["kw", /\b(?:package|import|object|class|case|val|var|def|override|inline|extends|with|derives|require|return|if|then|else|for|yield|match|given|using|new|type|trait|enum|transparent)\b/],
    ["ty", /\b[A-Z][A-Za-z0-9_]*(?:\.[A-Z][A-Za-z0-9_]*)*\b/],
    ["fn", /\b[a-z][A-Za-z0-9_]*(?=\s*[\[(])/],
    ["op", /=>|:=|==|!=|>=|<=|&&|\|\||<-|[=+\-*\/\%<>!&|?:.]/],
    ["num", /\b\d+\b/]
  ],
  plinth: haskellRules,
  plutarch: haskellRules,
  opshin: [
    ["cmt", /#[^\n]*/],
    ["str", /\x22\x22\x22[\s\S]*?\x22\x22\x22|"(?:\\"|[^"])*"|'(?:\\'|[^'])*'/],
    ["fn", /@[A-Za-z_][A-Za-z0-9_.]*/],
    ["kw", /\b(?:def|class|from|import|return|if|elif|else|for|while|in|is|not|and|or|as|with|lambda|pass|raise|assert|await|async|True|False|None)\b/],
    ["ty", /\b[A-Z][A-Za-z0-9_]*\b/],
    ["fn", /\b[a-z_][A-Za-z0-9_]*(?=\s*\()/],
    ["op", /==|!=|>=|<=|->|:=|[=+\-*\/\%<>!&|?:.,()\[\]{}]/],
    ["num", /\b\d+\b/]
  ]
};
const state = { contract: "auction", mode: "single", lang: DATA.defaultLang,
                left: "cardalog", right: "pebble", lineNumbers: true };
const cell = (c, l) => DATA.cells[c][l];
function ranked(contract) {
  return langOrder.map(k => ({ key: k, ...cell(contract, k) }))
    .sort((a, b) => a.fee_lovelace - b.fee_lovelace);
}
function rankOf(contract, key) { return ranked(contract).findIndex(r => r.key === key) + 1; }
function deltaBadge(label, lval, rval, kind) {
  if (lval == null || rval == null) return "";
  let text, cls;
  if (kind === "bytes") {
    const d = rval - lval;
    text = `${d > 0 ? "+" : ""}${fmtInt(d)} B ${label}`;
    cls = d < 0 ? "good" : d > 0 ? "bad" : "flat";
  } else {
    const pct = lval === 0 ? 0 : Math.round(((rval - lval) / lval) * 100);
    text = `${pct > 0 ? "+" : pct < 0 ? "−" : ""}${pct !== 0 ? Math.abs(pct) : 0}% ${label}`;
    cls = pct < 0 ? "good" : pct > 0 ? "bad" : "flat";
  }
  return `<span class="dbadge ${cls}" title="Right vs Left">${text}</span>`;
}
function renderContracts() {
  $("#contract-bar").innerHTML = contractOrder.map(c => {
    const m = DATA.contracts[c];
    return `<button type="button" role="tab" aria-selected="${state.contract === c}" class="cpill ${state.contract === c ? "active" : ""}" data-contract="${c}">
      <span class="cpill-title"><span>${esc(m.title)}</span><span class="vec-badge">${m.vectors}</span></span>
      <span class="cpill-sum">${esc(m.summary)}</span>
      <span class="cpill-meta"><span class="purpose-badge">${m.purpose}</span><span>${esc(m.abi)}</span></span></button>`;
  }).join("");
  document.querySelectorAll("[data-contract]").forEach(b =>
    b.addEventListener("click", () => selectContract(b.dataset.contract)));
}
function renderLeaderboard() {
  $("#lb-contract").textContent = DATA.contracts[state.contract].title;
  const activeKey = state.mode === "single" ? state.lang : state.left;
  $("#leaderboard-body").innerHTML = ranked(state.contract).map((r, ix) => {
    const L = langByKey[r.key];
    return `<tr class="crow ${r.key === activeKey ? "selected" : ""}" tabindex="0" data-lang="${r.key}" title="Open ${esc(L.name)} source">
      <td class="${ix === 0 ? "rank1" : ""}">#${ix + 1}</td>
      <td><span class="lname">${esc(L.name)}</span><span class="lpara">${esc(L.paradigm)}</span></td>
      <td><span class="fam-pill ${L.family ? "fam-yes" : "fam-no"}">${L.family ? "CABOL Family" : "Ecosystem"}</span></td>
      <td class="num">${fmtInt(r.flat_bytes)} B</td><td class="num">${fmtCpu(r.first_cpu)}</td>
      <td class="num">${fmtInt(r.first_mem)}</td>
      <td class="num ${ix === 0 ? "fee-best" : ""}">${fmtInt(r.fee_lovelace)} lov</td>
      <td class="num">${r.unchecked ? fmtInt(r.unchecked.fee_lovelace) + " lov" : "—"}</td>
      <td class="num">${fmtInt(r.loc)}</td><td class="num">${r.matched}/${r.total}</td></tr>`;
  }).join("");
  document.querySelectorAll(".crow").forEach(row => {
    const go = () => { state.mode = "single"; state.lang = row.dataset.lang; render(); };
    row.addEventListener("click", go);
    row.addEventListener("keydown", e => { if (e.key === "Enter" || e.key === " ") { e.preventDefault(); go(); } });
  });
}
function renderTabs() {
  const groups = [["CABOL Family", langOrder.filter(k => langByKey[k].family)],
                  ["Ecosystem", langOrder.filter(k => !langByKey[k].family)]];
  $("#tab-groups").innerHTML = groups.map(([label, keys]) =>
    `<div class="tab-group"><span class="group-lbl">${label}</span>` + keys.map(k => {
      const L = langByKey[k], rank = rankOf(state.contract, k);
      const active = state.mode === "single" ? state.lang === k : state.left === k;
      return `<button type="button" class="tab ${active ? "active" : ""}" data-tab="${k}"><span class="tab-name">${esc(L.name)}</span><span class="tab-rank ${rank === 1 ? "r1" : ""}">#${rank}</span><br><span class="tab-para">${esc(L.paradigm)}</span></button>`;
    }).join("") + `</div>`).join("");
  document.querySelectorAll("[data-tab]").forEach(b => b.addEventListener("click", () => {
    if (state.mode === "compare") state.left = b.dataset.tab; else state.lang = b.dataset.tab;
    render();
  }));
}
function metricBox(label, val) {
  return `<div class="metric"><div class="metric-lbl">${label}</div><div class="metric-val" title="${esc(String(val))}">${esc(String(val))}</div></div>`;
}
function renderPane(key) {
  const L = langByKey[key], c = cell(state.contract, key), rank = rankOf(state.contract, key);
  const o1 = c.o1 ? `<div class="pane-o1">-O1: ${fmtInt(c.o1.flat_bytes)} B flat · ${fmtCpu(c.o1.first_cpu)} CPU · ${fmtInt(c.o1.first_mem)} mem · ${fmtInt(c.o1.fee_lovelace)} lov fee (${c.o1.matched}/${c.o1.total})</div>` : "";
  const o3u = c.unchecked ? `<div class="pane-o1">O3 --unchecked: ${fmtInt(c.unchecked.flat_bytes)} B flat · ${fmtCpu(c.unchecked.first_cpu)} CPU · ${fmtInt(c.unchecked.first_mem)} mem · ${fmtInt(c.unchecked.fee_lovelace)} lov fee (${c.unchecked.matched}/${c.unchecked.total})</div>` : "";
  const hl = highlight(c.source.replace(/\n$/, ""), GRAMMARS[key] || []);
  const code = state.lineNumbers ? withLines(hl) : hl;
  return `<section class="pane" aria-label="${esc(L.name)} source">
    <div class="pane-head">
      <div class="pane-title">
        <span class="tname">${esc(L.name)}</span><span class="tpara">${esc(L.paradigm)}</span>
        <span class="tab-rank ${rank === 1 ? "r1" : ""}">fee #${rank}</span>
        <span class="fam-pill ${L.family ? "fam-yes" : "fam-no"}">${L.family ? "CABOL Family" : "Ecosystem"}</span>
        <span class="pane-actions"><button type="button" class="btn" data-copy="${key}">Copy source</button></span>
      </div>
      <div class="metric-strip">
        ${metricBox("Flat bytes", fmtInt(c.flat_bytes) + " B")}
        ${metricBox("CPU · 1st accept", fmtCpu(c.first_cpu))}
        ${metricBox("Memory · 1st accept", fmtInt(c.first_mem))}
        ${metricBox("Fee score", fmtInt(c.fee_lovelace) + " lov")}
        ${c.unchecked ? metricBox("Fee O3 --unchecked", fmtInt(c.unchecked.fee_lovelace) + " lov") : ""}
        ${metricBox("Source LOC", fmtInt(c.loc))}
        ${metricBox("Verdicts", `${c.matched}/${c.total}`)}
      </div>
      <div class="pane-path">${esc(c.path)} · metrics: ${esc(c.metrics_source)}</div>${o1}${o3u}
    </div>
    <pre class="code"><code>${code}</code></pre></section>`;
}
function renderPanes() {
  const panes = $("#panes"), delta = $("#delta-bar");
  if (state.mode === "compare") {
    panes.className = "panes compare";
    panes.innerHTML = renderPane(state.left) + renderPane(state.right);
    const l = cell(state.contract, state.left), r = cell(state.contract, state.right);
    delta.classList.remove("hidden");
    delta.innerHTML = `<span class="dlabel">${esc(langByKey[state.right].name)} vs ${esc(langByKey[state.left].name)} (Right vs Left):</span>` +
      deltaBadge("Flat", l.flat_bytes, r.flat_bytes, "bytes") +
      deltaBadge("CPU", l.first_cpu, r.first_cpu, "pct") +
      deltaBadge("Mem", l.first_mem, r.first_mem, "pct") +
      deltaBadge("Fee", l.fee_lovelace, r.fee_lovelace, "pct");
  } else {
    panes.className = "panes";
    panes.innerHTML = renderPane(state.lang);
    delta.classList.add("hidden"); delta.innerHTML = "";
  }
  document.querySelectorAll("[data-copy]").forEach(btn =>
    btn.addEventListener("click", () => copySource(btn.dataset.copy, btn)));
}
async function copySource(key, btn) {
  const text = cell(state.contract, key).source;
  try { await navigator.clipboard.writeText(text); }
  catch (err) {
    const ta = document.createElement("textarea");
    ta.value = text; ta.style.position = "fixed"; ta.style.opacity = "0";
    document.body.appendChild(ta); ta.select();
    try { document.execCommand("copy"); } catch (e2) { /* clipboard unavailable */ }
    ta.remove();
  }
  const old = btn.textContent; btn.textContent = "Copied";
  setTimeout(() => { btn.textContent = old; }, 1400);
}
function fillSelect(id, val) {
  const sel = $(id);
  sel.innerHTML = langOrder.map(k =>
    `<option value="${k}" ${k === val ? "selected" : ""}>${esc(langByKey[k].name)}</option>`).join("");
}
function renderControls() {
  $("#mode-single").classList.toggle("active", state.mode === "single");
  $("#mode-compare").classList.toggle("active", state.mode === "compare");
  $("#compare-controls").classList.toggle("hidden", state.mode !== "compare");
  fillSelect("#sel-left", state.left); fillSelect("#sel-right", state.right);
  const t = $("#toggle-lines");
  t.classList.toggle("active", state.lineNumbers);
  t.setAttribute("aria-pressed", String(state.lineNumbers));
}
function syncHash() {
  const h = state.mode === "compare"
    ? `#${state.contract}/${state.left}+${state.right}`
    : `#${state.contract}/${state.lang}`;
  history.replaceState(null, "", h);
}
function render() { renderContracts(); renderLeaderboard(); renderTabs(); renderControls(); renderPanes(); syncHash(); }
function applyDefaultsForContract() {
  const d = DATA.compareDefaults[state.contract];
  if (d) { state.left = d[0]; state.right = d[1]; }
}
function selectContract(c) {
  if (!DATA.contracts[c]) return;
  state.contract = c;
  if (state.mode === "compare") applyDefaultsForContract();
  render();
}
function parseHash() {
  const h = location.hash.replace(/^#/, "");
  const [c, rest] = h.split("/");
  if (c && DATA.contracts[c]) state.contract = c;
  if (!rest) return;
  if (rest.includes("+")) {
    const [l, r] = rest.split("+");
    if (langByKey[l] && langByKey[r]) { state.mode = "compare"; state.left = l; state.right = r; }
  } else if (langByKey[rest]) { state.mode = "single"; state.lang = rest; }
}
function cycleLang(dir) {
  const cur = state.mode === "compare" ? state.left : state.lang;
  const ix = (langOrder.indexOf(cur) + dir + langOrder.length) % langOrder.length;
  if (state.mode === "compare") state.left = langOrder[ix]; else state.lang = langOrder[ix];
  render();
}
function jumpTab(n) {
  const key = langOrder[n - 1]; if (!key) return;
  if (state.mode === "compare") state.left = key; else state.lang = key;
  render();
}
function renderProvenance() {
  const p = DATA.provenance;
  $("#provenance").innerHTML =
    `Generated by <code>scripts/gen_language_shootout.py</code> from <code>comparison/v3-bench/results/wave4e/</code> ` +
    `(<code>after-o3.json</code> @ ${esc(p.o3_git_head.slice(0, 12))}, <code>after-o1.json</code>, <code>external.json</code> @ ${esc(p.external_git_head.slice(0, 12))} with Aiken and Pebble refreshed from ${esc(p.refresh_base.slice(0, 12))}). ` +
    `Evaluator ${esc(p.pluc_version)} · txFeePerByte ${esc(String(p.params.txFeePerByte))}, priceMemory ${esc(String(p.params.priceMemory))}, priceSteps ${esc(String(p.params.priceSteps))}. ` +
    `Fee Score = witness_bytes × txFeePerByte + first_mem × priceMemory + first_cpu × priceSteps, matching the benchmark dashboard. ` +
    `Companion pages: <a href="benchmark-dashboard.html">Benchmark Dashboard</a> · <a href="v0.2.0-language-changes.html">v0.2.0 Language Changes</a>.`;
}
$("#mode-single").addEventListener("click", () => {
  if (state.mode === "compare") state.lang = state.left;
  state.mode = "single"; render();
});
$("#mode-compare").addEventListener("click", () => {
  state.mode = "compare";
  if (state.left === state.right) applyDefaultsForContract();
  render();
});
$("#btn-swap").addEventListener("click", () => {
  const t = state.left; state.left = state.right; state.right = t; render();
});
$("#sel-left").addEventListener("change", e => { state.left = e.target.value; render(); });
$("#sel-right").addEventListener("change", e => { state.right = e.target.value; render(); });
$("#toggle-lines").addEventListener("click", () => { state.lineNumbers = !state.lineNumbers; render(); });
document.addEventListener("keydown", e => {
  const tag = (e.target && e.target.tagName) || "";
  if (tag === "INPUT" || tag === "SELECT" || tag === "TEXTAREA" || (e.target && e.target.isContentEditable)) return;
  if (e.key === "ArrowRight") { e.preventDefault(); cycleLang(1); }
  else if (e.key === "ArrowLeft") { e.preventDefault(); cycleLang(-1); }
  else if (/^[1-9]$/.test(e.key)) { jumpTab(Number(e.key)); }
});
window.addEventListener("hashchange", () => { parseHash(); render(); });
parseHash();
renderProvenance();
render();
"""


def top30_section() -> str:
    """Static Batches 1-3 summary from the current top-30 results, if present."""
    path = ROOT / "comparison" / "v3-bench-top30" / "results.json"
    if not path.is_file():
        return ""
    doc = json.loads(path.read_text(encoding="utf-8"))
    cells = doc.get("cells") or []
    langs = ["cabol", "pascard", "adabasic", "cardalog", "karda"]
    labels = {
        "cabol": "CABOL", "pascard": "PasCard", "adabasic": "AdaBasic",
        "cardalog": "CardaLog", "karda": "Karda",
    }
    by = {(c["slug"], c["lang"], c["mode"]): c for c in cells}
    slugs = []
    for c in cells:
        if c["slug"] not in slugs:
            slugs.append(c["slug"])
    head = "".join(f"<th class=\"num\">{html.escape(labels[k])}</th>" for k in langs)
    rows = []
    max_flat = 0
    parity = bool(cells) and len(cells) == len(slugs) * len(langs) * 2
    for slug in slugs:
        tds = []
        for lang in langs:
            checked = by.get((slug, lang, "checked"))
            unchecked = by.get((slug, lang, "unchecked"))
            if checked is None or unchecked is None:
                parity = False
                tds.append("<td class=\"num\">—</td>")
                continue
            for cell in (checked, unchecked):
                flat = cell.get("flat_bytes") or 0
                max_flat = max(max_flat, flat)
                if cell.get("status") != "ok" or flat >= 16384:
                    parity = False
                if any(not row.get("ok") for row in cell.get("business") or []):
                    parity = False
            if any(not row.get("ok") for row in checked.get("structural") or []):
                parity = False
            biz = checked.get("business") or []
            passed = sum(1 for row in biz if row.get("ok"))
            tds.append(
                f"<td class=\"num\">{checked.get('flat_bytes', 0):,} B"
                f"<br>{passed}/{len(biz)}</td>"
            )
        rows.append(
            f"<tr><td>{html.escape(slug)}</td>{''.join(tds)}</tr>"
        )
    n_contracts = len(slugs)
    n_cells = len(cells)
    mark = "100% business-vector parity" if parity else "parity incomplete"
    return f"""
  <div class="card">
    <div class="card-head"><h2>Top-30 Next-Gen Shootout ({n_contracts}/30)</h2>
      <span class="sub" style="margin:0">{n_cells} cells · checked <code>-O3</code> Flat and business verdicts · {mark}</span></div>
    <p class="sub">Fifteen contracts × five CABOL-family languages × checked and <code>--unchecked</code> <code>-O3</code>. Each language cell is checked Flat size and business pass/total. Detail is in <code>comparison/v3-bench-top30/RESULTS.md</code>. Largest Flat in this table: {max_flat:,} B (envelope 16,384 B).</p>
    <div class="table-wrap"><table>
      <thead><tr><th>Contract</th>{head}</tr></thead>
      <tbody>{''.join(rows)}</tbody>
    </table></div>
  </div>
"""


def build_html(data: dict) -> str:
    payload = json.dumps(data, ensure_ascii=True, separators=(",", ":"))
    payload = payload.replace("</script", "<\\/script")
    page = HTML_TEMPLATE.replace("__TOP30_SECTION__", top30_section())
    page = page.replace("__LEADERBOARD_SECTION__", LEADERBOARD_SECTION)
    page = page.replace("__VIEWER_SECTION__", VIEWER_SECTION)
    page = page.replace("__DATA_JSON__", payload)
    page = page.replace("__APP_JS__", APP_JS.strip())
    for token in ("__TOP30_SECTION__", "__LEADERBOARD_SECTION__", "__VIEWER_SECTION__", "__DATA_JSON__", "__APP_JS__"):
        if token in page:
            raise ValueError(f"unreplaced template token: {token}")
    return page


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--out", type=Path, default=OUT_HTML, help="output HTML path")
    args = ap.parse_args(argv)
    try:
        data = collect_data()
    except (FileNotFoundError, ValueError, KeyError) as exc:
        print(f"gen_language_shootout: {exc}", file=sys.stderr)
        return 1
    html = build_html(data)
    args.out.parent.mkdir(parents=True, exist_ok=True)
    args.out.write_text(html, encoding="utf-8")
    cells = sum(1 for v in data["cells"].values() for _ in v)
    print(f"wrote {args.out} ({len(html)} bytes, {cells}/48 cells)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
