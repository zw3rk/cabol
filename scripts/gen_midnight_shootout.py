#!/usr/bin/env python3
"""Generate the interactive Midnight Performance Shootout report.

Reads comparison/midnight-bench/manifest.json, results.json and the
contract sources under contracts/ (all produced by run_midnight_bench.py
from real executions) and emits a self-contained docs/midnight-shootout.html
with toolchain provenance, metric comparison charts, tabbed syntax-
highlighted sources for all 9 languages x 4 workloads, the semantic
verdict parity table, and a live-proving section (every mapped workload x
language x vector proved and verified live through
cabol-midnight-proof-adapter prove-and-verify in the bench run, plus
the certified commit-boundary attempt verbatim). Live external compilers (compactc on every workload;
damp/minocrab/moriarty when a runnable binary exists) appear as measured rows;
unavailable toolchains are shown with their exact rev/build instructions.
No metric is estimated for any toolchain.

Usage:
    python3 scripts/gen_midnight_shootout.py [--out PATH]
    python3 scripts/gen_midnight_shootout.py --self-test
"""

from __future__ import annotations

import argparse
import base64
import hashlib
import html
import json
import re
import sys
from datetime import datetime, timezone
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
BENCH = ROOT / "comparison" / "midnight-bench"
OUT_HTML = ROOT / "docs" / "midnight-shootout.html"

WORKLOADS = ["01-counter", "02-witness-auth", "03-map-vault", "04-shielded-escrow"]
LANGS = [
    ("cabol", "CABOL", "counter.cabol"),
    ("pascard", "PasCard", "counter.pascard"),
    ("adabasic", "AdaBasic", "counter.abas"),
    ("cardalog", "CardaLog", "counter.clog"),
    ("karda", "Karda", "counter.karda"),
    ("compact", "Compact", "counter.compact"),
    ("minocrab", "MinoCrab", "counter.rs"),
    ("damp", "Damp", "counter.lean"),
    ("moriarty", "Moriarty", "counter.mori"),
]
# Per-workload source basenames differ; resolve from the runner's table.
SRC_BY_WORKLOAD = {
    "01-counter": {"cabol": "counter.cabol", "pascard": "counter.pascard",
                   "adabasic": "counter.abas", "cardalog": "counter.clog",
                   "karda": "counter.karda", "compact": "counter.compact",
                   "minocrab": "counter.rs", "damp": "counter.lean",
                   "moriarty": "counter.mori"},
    "02-witness-auth": {"cabol": "witness_auth.cabol", "pascard": "witness_auth.pascard",
                        "adabasic": "witness_auth.abas", "cardalog": "witness_auth.clog",
                        "karda": "witness_auth.karda", "compact": "witness_auth.compact",
                        "minocrab": "witness_auth.rs", "damp": "witness_auth.lean",
                        "moriarty": "witness_auth.mori"},
    "03-map-vault": {"cabol": "map_vault.cabol", "pascard": "map_vault.pascard",
                     "adabasic": "map_vault.abas", "cardalog": "map_vault.clog",
                     "karda": "map_vault.karda", "compact": "map_vault.compact",
                     "minocrab": "map_vault.rs", "damp": "map_vault.lean",
                     "moriarty": "map_vault.mori"},
    "04-shielded-escrow": {"cabol": "shielded_escrow.cabol", "pascard": "shielded_escrow.pascard",
                           "adabasic": "shielded_escrow.abas", "cardalog": "shielded_escrow.clog",
                           "karda": "shielded_escrow.karda", "compact": "shielded_escrow.compact",
                           "minocrab": "shielded_escrow.rs", "damp": "shielded_escrow.lean",
                           "moriarty": "shielded_escrow.mori"},
}


def cell_totals(cell: dict) -> dict:
    art = cell.get("artifact") or {}
    wires = body = zkir = bzkir = pub = None
    circs = art.get("circuits") or []
    if circs:
        wires = sum((c.get("execIr") or {}).get("wires") or 0 for c in circs)
        body = sum((c.get("execIr") or {}).get("bodySteps") or 0 for c in circs)
        pub = sum((c.get("abi") or {}).get("publicInputs") or 0 for c in circs)
        zvals = [c.get("zkirBytes") for c in circs if c.get("zkirBytes") is not None]
        bvals = [c.get("bzkirBytes") for c in circs if c.get("bzkirBytes") is not None]
        zkir = sum(zvals) if zvals else None
        bzkir = sum(bvals) if bvals else None
    return {
        "checkMs": cell.get("compileCheckMedianMs"),
        "bundleMs": cell.get("bundleCompileMs"),
        "bundleBytes": art.get("bundleBytes"),
        "wires": wires, "bodySteps": body, "publicInputs": pub,
        "zkirBytes": zkir, "bzkirBytes": bzkir,
        "circuitCount": len(circs),
    }


def collect_data() -> dict:
    manifest = json.loads((BENCH / "manifest.json").read_text(encoding="utf-8"))
    results = json.loads((BENCH / "results.json").read_text(encoding="utf-8"))
    cells = {}
    for cell in results.get("cells") or []:
        row = {"workload": cell.get("workload"), "language": cell.get("language"),
               "status": cell.get("status"), "source": cell.get("source"),
               "errorTail": (cell.get("errorTail") or "")[-400:] or None,
               "note": cell.get("note")}
        row.update(cell_totals(cell))
        row["circuits"] = (cell.get("artifact") or {}).get("circuits") or []
        cells.setdefault(cell.get("workload"), {})[cell.get("language")] = row
    sources = {}
    for w in WORKLOADS:
        sources[w] = {}
        for lang, _label, _base in LANGS:
            p = BENCH / "contracts" / w / lang / SRC_BY_WORKLOAD[w][lang]
            text = p.read_text(encoding="utf-8") if p.is_file() else ""
            sources[w][lang] = {"path": str(p.relative_to(ROOT)) if p.is_file() else str(p),
                                "lines": text.count("\n") + (1 if text else 0), "text": text}
    return {
        "generated_at": datetime.now(timezone.utc).strftime("%Y-%m-%d %H:%M UTC"),
        "repo_head": results.get("repoHead") or manifest.get("repoHead"),
        "manifest": manifest,
        "results": {
            "parity_mode": results.get("parityMode"),
            "parity_summary": results.get("paritySummary"),
            "proving": results.get("proving"),
            "proving_note": results.get("provingNote"),
            "adapter_probe": results.get("adapterProbe"),
            "adapter_attempts": results.get("adapterAttempts") or [],
            "adapter_attempt_summary": results.get("adapterAttemptSummary"),
            "certified_commit_proof": results.get("certifiedCommitProof"),
        },
        "cells": cells,
        "parity": results.get("parity") or [],
        "sources": sources,
    }


KEYWORDS = {
    "cabol": ["IDENTIFICATION", "ENVIRONMENT", "DATA", "PROCEDURE", "DIVISION",
              "CONTRACT-ID", "WORKING-STORAGE", "LEDGER-STORAGE", "LINKAGE",
              "SECTION", "ENTRY-POINT", "REJECT-TRANSACTION", "MOVE", "COMPUTE",
              "IF", "THEN", "END-IF", "GOBACK", "EXIT-CIRCUIT", "VALUE", "USING",
              "WITH", "DISCLOSURE", "RETURNING", "COMPILER-TARGET", "TO"],
    "pascard": ["program", "target", "ledger", "circuit", "params", "begin",
                "end", "return", "with", "disclosure", "EndProgram"],
    "adabasic": ["CONTRACT", "TARGET", "LEDGER", "INITIAL", "VALIDATOR",
                 "ARGUMENT", "AS", "WRITE", "RETURN", "WITH", "DISCLOSURE",
                 "END", "VECTOR", "UINT64"],
    "cardalog": ["module", "use_module", "target", "new_ledger", "predicate",
                 "argument", "determinism", "det", "public_input",
                 "write_after_success", "read_after_success",
                 "return_after_success", "entry", "disclosed", "once"],
    "karda": ["imports", "export"],
    "compact": ["export", "circuit", "ledger", "witness", "constructor",
                "include", "import", "type", "Vector", "Uint", "Bytes"],
    "minocrab": ["pub", "fn", "struct", "use", "let", "mut", "return", "impl"],
    "damp": ["import", "def", "theorem", "namespace", "end", "private"],
    "moriarty": ["language", "agreement", "state", "action", "requires", "let", "next", "ensures", "emit", "asset", "transfer", "liability"],
}
TOKEN_RE = re.compile(
    r"(?P<comment>:-.*$|//.*$|/\*.*?\*/|#[^\n]*|--)"
    r"|(?P<string>\"(?:[^\"\\]|\\.)*\"|'(?:[^'\\]|\\.)*')"
    r"|(?P<number>\b\d[\d_]*\b)"
    r"|(?P<word>[A-Za-z_][A-Za-z0-9_'.\-]*)", re.MULTILINE | re.DOTALL)


def highlight_code(text: str, lang: str) -> str:
    words = {w.lower() for w in KEYWORDS.get(lang, [])}
    ci = lang in ("cabol", "adabasic")

    def repl(m: re.Match) -> str:
        kind = m.lastgroup
        tok = html.escape(m.group(0))
        if kind == "comment":
            return f'<span class="tok-c">{tok}</span>'
        if kind == "string":
            return f'<span class="tok-s">{tok}</span>'
        if kind == "number":
            return f'<span class="tok-n">{tok}</span>'
        if m.group(0).lower() in words or (ci and m.group(0).upper() in words):
            return f'<span class="tok-k">{tok}</span>'
        if lang == "karda" and m.group(0)[:1].isupper():
            return f'<span class="tok-t">{tok}</span>'
        return tok

    # Escape first, then highlight on the escaped text (tokens contain no
    # HTML metacharacters except quotes handled below).
    escaped = html.escape(text, quote=False)
    return TOKEN_RE.sub(repl, escaped)


def render_html(data: dict) -> str:
    highlighted = {}
    for w in WORKLOADS:
        highlighted[w] = {}
        for lang, _label, _b in LANGS:
            highlighted[w][lang] = highlight_code(data["sources"][w][lang]["text"], lang)
    payload = json.dumps(data, indent=1).replace("</", "<\\/")
    page = HTML_TEMPLATE.replace("__SHOOTOUT_JSON__", payload)
    panels = []
    for w in WORKLOADS:
        for lang, label, _b in LANGS:
            src = data["sources"][w][lang]
            cls = "" if (w == WORKLOADS[0] and lang == "cabol") else " hidden"
            panels.append(
                f'<div class="src-panel{cls}" data-w="{html.escape(w)}" data-lang="{html.escape(lang)}">'
                f'<p class="srcpath">{html.escape(label)} · {html.escape(src["path"])} · '
                f'{src["lines"]} lines</p>'
                f'<pre class="src">{highlighted[w][lang]}</pre></div>')
    page = page.replace("__SOURCE_TABS__", "\n".join(panels))
    m = re.search(r"<script>(.*?)</script>", page, re.DOTALL)
    if not m:
        raise ValueError("inline <script> block not found for CSP hash")
    csp_hash = "'sha256-" + base64.b64encode(hashlib.sha256(m.group(1).encode("utf-8")).digest()).decode("ascii") + "'"
    page = page.replace("__CSP_SCRIPT_HASH__", csp_hash)
    return page


HTML_TEMPLATE = r"""<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1.0">
<title>CABOL Midnight Performance Shootout</title>
<meta http-equiv="Content-Security-Policy" content="default-src 'self'; script-src 'self' __CSP_SCRIPT_HASH__; style-src 'self' 'unsafe-inline'; img-src 'self' data:; font-src 'self'; connect-src 'self'; object-src 'none'; base-uri 'self'; form-action 'self'">
<style>
  :root {
    --bg: #101418; --surface: #171d24; --surface-2: #1f2731; --border: #2e3947;
    --text: #e8eef4; --muted: #9aa8b5; --accent: #4cc2a5; --amber: #e0a83e;
    --red: #ef6a5e; --blue: #5ea8e8;
    --mono: ui-monospace, SFMono-Regular, Menlo, Monaco, Consolas, monospace;
    --sans: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, Helvetica, Arial, sans-serif;
  }
  * { box-sizing: border-box; }
  body { margin: 0; background: var(--bg); color: var(--text); font-family: var(--sans); line-height: 1.55; }
  .wrap { max-width: 1240px; margin: 0 auto; padding: 28px 24px 72px; }
  header { display: flex; justify-content: space-between; align-items: flex-end; flex-wrap: wrap; gap: 16px; padding-bottom: 20px; border-bottom: 1px solid var(--border); }
  h1 { margin: 0 0 6px; font-size: clamp(1.55rem, 3vw, 2.2rem); letter-spacing: -0.02em; }
  h2 { margin: 0; font-size: 1.22rem; }
  .sub { color: var(--muted); font-size: 0.95rem; margin: 0; max-width: 78ch; }
  .pill { font-family: var(--mono); font-size: 0.78rem; color: var(--accent); background: rgba(76,194,165,0.12); border: 1px solid rgba(76,194,165,0.35); padding: 5px 11px; border-radius: 999px; }
  .kpis { display: grid; grid-template-columns: repeat(auto-fit, minmax(210px, 1fr)); gap: 14px; margin: 24px 0 8px; }
  .kpi { background: var(--surface); border: 1px solid var(--border); border-radius: 10px; padding: 16px 18px; }
  .kpi-lbl { font-size: 0.76rem; text-transform: uppercase; letter-spacing: 0.06em; color: var(--muted); }
  .kpi-val { font-size: 1.7rem; font-weight: 700; margin: 4px 0; font-variant-numeric: tabular-nums; }
  .kpi-sub { font-size: 0.82rem; color: var(--muted); }
  .card { background: var(--surface); border: 1px solid var(--border); border-radius: 10px; padding: 20px 22px; margin: 22px 0; }
  .card-head { display: flex; justify-content: space-between; align-items: center; flex-wrap: wrap; gap: 12px; margin-bottom: 14px; }
  .controls { display: flex; gap: 8px; flex-wrap: wrap; }
  .btn { background: var(--surface-2); color: var(--muted); border: 1px solid var(--border); padding: 6px 12px; border-radius: 7px; cursor: pointer; font-size: 0.83rem; font-weight: 600; }
  .btn:hover { color: var(--text); border-color: var(--accent); }
  .btn.active { background: rgba(76,194,165,0.16); color: var(--text); border-color: var(--accent); }
  .btn:focus-visible, select:focus-visible { outline: 3px solid var(--accent); outline-offset: 2px; }
  .bar-list { display: flex; flex-direction: column; gap: 9px; margin-top: 6px; }
  .bar-item { display: grid; grid-template-columns: 130px 1fr 110px; align-items: center; gap: 10px; font-size: 0.86rem; }
  .bar-name { font-weight: 600; white-space: nowrap; overflow: hidden; text-overflow: ellipsis; }
  .bar-track { height: 18px; background: #0b0f13; border: 1px solid var(--border); border-radius: 5px; overflow: hidden; }
  .bar-fill { height: 100%; background: var(--accent); transition: width 0.25s ease; }
  .bar-fill.ref { background: repeating-linear-gradient(45deg, #45525f, #45525f 6px, #39434d 6px, #39434d 12px); }
  .bar-val { font-family: var(--mono); text-align: right; font-size: 0.8rem; font-variant-numeric: tabular-nums; color: var(--muted); }
  .note { color: var(--muted); font-size: 0.85rem; }
  .warn { color: var(--amber); font-size: 0.85rem; }
  .table-wrap { overflow-x: auto; border: 1px solid var(--border); border-radius: 8px; margin-top: 10px; }
  table { width: 100%; border-collapse: collapse; font-size: 0.84rem; }
  th, td { padding: 8px 11px; text-align: left; border-bottom: 1px solid var(--border); vertical-align: top; }
  th { background: var(--surface-2); font-size: 0.74rem; text-transform: uppercase; letter-spacing: 0.05em; color: var(--muted); }
  tr:last-child td { border-bottom: none; }
  td.num, th.num { text-align: right; font-family: var(--mono); font-variant-numeric: tabular-nums; white-space: nowrap; }
  .mono { font-family: var(--mono); font-size: 0.76rem; word-break: break-all; }
  .badge-ok { background: rgba(76,194,165,0.15); color: var(--accent); padding: 2px 8px; border-radius: 999px; font-family: var(--mono); font-size: 0.72rem; white-space: nowrap; }
  .badge-na { background: rgba(224,168,62,0.14); color: var(--amber); padding: 2px 8px; border-radius: 999px; font-family: var(--mono); font-size: 0.72rem; white-space: nowrap; }
  .badge-no { background: rgba(239,106,94,0.14); color: var(--red); padding: 2px 8px; border-radius: 999px; font-family: var(--mono); font-size: 0.72rem; white-space: nowrap; }
  pre.src { background: #0b0f13; border: 1px solid var(--border); border-radius: 8px; padding: 14px 16px; overflow-x: auto; font-family: var(--mono); font-size: 0.8rem; line-height: 1.5; margin: 0; }
  pre.src .tok-k { color: #7dd3fc; font-weight: 600; }
  pre.src .tok-s { color: #a5d6a7; }
  pre.src .tok-n { color: #f0b26b; }
  pre.src .tok-c { color: #7d8b99; font-style: italic; }
  pre.src .tok-t { color: #d8b4fe; }
  .srcpath { font-family: var(--mono); font-size: 0.74rem; color: var(--muted); margin: 0 0 8px; }
  select { background: var(--surface-2); color: var(--text); border: 1px solid var(--border); border-radius: 7px; padding: 6px 10px; font-size: 0.83rem; }
  footer { margin-top: 30px; padding-top: 16px; border-top: 1px solid var(--border); color: var(--muted); font-size: 0.82rem; }
  .hidden { display: none; }
  @media (max-width: 560px) {
    .bar-item { grid-template-columns: 1fr; gap: 4px; }
    .bar-name { white-space: normal; }
    .bar-val { text-align: left; }
    footer, footer code { overflow-wrap: anywhere; }
    .wrap { padding: 20px 14px 56px; }
  }
</style>
</head>
<body>
<div class="wrap">
  <header>
    <div>
      <h1>Midnight Performance Shootout</h1>
      <p class="sub">CABOL family (CABOL, PasCard, AdaBasic, CardaLog, Karda) measured by real
      compiler and <code>zkir</code> executions in <code>comparison/midnight-bench/</code>, with live
      Compact (<code>compactc</code>) compiles per workload, live
      proof-adapter <code>prove-and-verify</code> attempts per vector, and MinoCrab / Damp
      shown at their exact pinned revs. Unavailable toolchains carry no metrics.</p>
    </div>
    <div class="pill" id="gen-stamp"></div>
  </header>
  <div class="kpis" id="kpi-row"></div>

  <div class="card">
    <div class="card-head">
      <h2>1. Toolchain provenance</h2>
      <span class="note" id="prov-summary"></span>
    </div>
    <p class="sub">Every row is a real host probe from <code>comparison/midnight-bench/manifest.json</code>.
    Measured compilers are distinguished from reference-only unavailable toolchains; unavailable rows
    show the exact build/fetch instructions recorded by the runner.</p>
    <div class="table-wrap"><table>
      <thead><tr><th>Tool</th><th>Status</th><th>Version</th><th>SHA-256</th><th>Path / instructions</th></tr></thead>
      <tbody id="prov-body"></tbody>
    </table></div>
  </div>

  <div class="card">
    <div class="card-head">
      <h2>2. Metric comparison</h2>
      <div class="controls" id="metric-controls" role="group" aria-label="Metric"></div>
    </div>
    <div class="controls" id="workload-controls" role="group" aria-label="Workload" style="margin-bottom:12px;"></div>
    <div id="chart-note" class="note"></div>
    <div class="bar-list" id="chart"></div>
    <div class="table-wrap"><table>
      <thead><tr>
        <th>Workload</th><th>Language</th><th>Status</th>
        <th class="num">Check ms (median)</th><th class="num">Bundle compile ms</th>
        <th class="num">Bundle bytes</th><th class="num">Circuits</th>
        <th class="num">Wires</th><th class="num">Body steps</th>
        <th class="num">Public inputs</th><th class="num">ZKIR bytes</th><th class="num">BZKIR bytes</th>
      </tr></thead>
      <tbody id="metrics-body"></tbody>
    </table></div>
    <p class="note" id="proving-note"></p>
  </div>

  <div class="card">
    <div class="card-head">
      <h2>3. Live proving — cabol-midnight-proof-adapter</h2>
      <span class="note" id="proving-summary"></span>
    </div>
    <p class="sub" id="proving-sub">Every mapped workload × language × vector was executed live through
    <code>prove-and-verify</code> in the bench run: the adapter interprets the bundle exec-IR,
    proves over the bundle's own ZKIR circuit and keys, and verifies client-side — accept means
    a verified proof (real proof bytes, measured prove/verify times), reject means a sound
    refusal with no proof emitted. Vectors whose circuit or guard is absent in a language are
    not executed. The certified <code>PURE-HASH-COMMITMENT/commit</code> attempt (in-run compiled
    commit bundle + adapter) is reported as recorded below.</p>
    <div class="table-wrap"><table>
      <thead><tr><th>Workload</th><th>Language</th><th>Vector</th><th>Expected</th>
      <th class="num">Attempt ms</th><th>Exit</th><th>Adapter error</th><th class="num">Proof bytes</th></tr></thead>
      <tbody id="proving-body"></tbody>
    </table></div>
    <p class="note" id="certified-note"></p>
  </div>

  <div class="card">
    <div class="card-head">
      <h2>4. Sources — all languages, all workloads</h2>
      <div class="controls" id="src-workload-controls" role="group" aria-label="Source workload"></div>
    </div>
    <div class="controls" id="src-lang-controls" role="group" aria-label="Source language" style="margin-bottom:12px;"></div>
    <div id="src-panels">__SOURCE_TABS__</div>
  </div>

  <div class="card">
    <div class="card-head">
      <h2>5. Semantic verdict parity</h2>
      <select id="parity-filter" aria-label="Filter parity by workload"></select>
    </div>
    <p class="sub" id="parity-summary"></p>
    <div class="table-wrap"><table>
      <thead><tr><th>Workload</th><th>Language</th><th>Vector</th><th>Expected</th><th>Actual</th><th>Result</th><th>Basis</th></tr></thead>
      <tbody id="parity-body"></tbody>
    </table></div>
  </div>

  <footer><span id="foot-left"></span><span>Source of truth: <code>comparison/midnight-bench/results.json</code> + <code>manifest.json</code></span></footer>
</div>
<script>
"use strict";
const DATA = __SHOOTOUT_JSON__;
const LANG_LABELS = {cabol: "CABOL", pascard: "PasCard", adabasic: "AdaBasic",
  cardalog: "CardaLog", karda: "Karda", compact: "Compact", minocrab: "MinoCrab", damp: "Damp", moriarty: "Moriarty"};
const ORDER = ["cabol", "pascard", "adabasic", "cardalog", "karda", "compact", "minocrab", "damp", "moriarty"];
const WORKLOADS = Object.keys(DATA.sources);
const METRICS = [
  ["checkMs", "Check time (median ms)", 1],
  ["bundleMs", "Bundle compile ms", 1],
  ["bundleBytes", "Bundle bytes", 0],
  ["wires", "Generated execution-code wires (total)", 0],
  ["bodySteps", "Generated execution-code body steps (total)", 0],
  ["zkirBytes", "ZKIR bytes (total)", 0],
  ["bzkirBytes", "BZKIR bytes (total)", 0]
];
let state = {workload: WORKLOADS[0], metric: "checkMs", srcWorkload: WORKLOADS[0], srcLang: "cabol"};

function fmt(v, dec) {
  if (v === null || v === undefined) return "—";
  if (dec) return Number(v).toFixed(1);
  return Number(v).toLocaleString("en-US");
}
function esc(s) {
  return String(s === null || s === undefined ? "" : s)
    .replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;")
    .replace(/"/g, "&quot;").replace(/'/g, "&#39;");
}
function badge(status) {
  if (status === "available" || status === "compiled_bundle" || status === "checked" || status === "measured") return '<span class="badge-ok">' + esc(status) + "</span>";
  if (status === "unavailable" || status === "reference_only_toolchain_unavailable") return '<span class="badge-na">' + esc(status) + "</span>";
  return '<span class="badge-no">' + esc(status) + "</span>";
}
function kpi(label, val, sub) {
  return '<div class="kpi"><div class="kpi-lbl">' + label + '</div><div class="kpi-val">' + val +
    '</div><div class="kpi-sub">' + sub + "</div></div>";
}
function renderKpis() {
  const tools = Object.values(DATA.manifest.tools);
  const avail = tools.filter(function (t) { return t.status === "available"; }).length;
  const cells = [];
  WORKLOADS.forEach(function (w) { ORDER.forEach(function (l) { if (DATA.cells[w] && DATA.cells[w][l]) cells.push(DATA.cells[w][l]); }); });
  const measured = cells.filter(function (c) { return c.checkMs !== null && c.checkMs !== undefined; }).length;
  const ps = DATA.results.parity_summary || {};
  const as = DATA.results.adapter_attempt_summary || {};
  document.getElementById("kpi-row").innerHTML =
    kpi("Measured cells", measured + " / " + cells.length, "compilers with real executions (incl. live compactc)") +
    kpi("Toolchains available", avail + " / " + tools.length, "real host probes (manifest.json)") +
    kpi("Adapter attempts", (as.verified || 0) + " / " + (as.attempted || 0), "verified of live prove-and-verify attempts") +
    kpi("Parity executed", (ps.passed || 0) + " / " + (ps.executed || 0), "passed of executed verdict checks") +
    kpi("Not executed", ps.notExecuted || 0, "no prover / circuit not enrolled in that ABI") +
    kpi("Workloads", WORKLOADS.length, ORDER.length + " languages each");
  document.getElementById("gen-stamp").textContent = "generated " + DATA.generated_at + " · " + (DATA.repo_head || "").slice(0, 9);
  document.getElementById("foot-left").textContent = "Repo HEAD " + (DATA.repo_head || "unknown");
}
function renderProvenance() {
  const rows = [];
  let avail = 0;
  Object.keys(DATA.manifest.tools).sort().forEach(function (name) {
    const t = DATA.manifest.tools[name];
    if (t.status === "available") avail += 1;
    const rev = t.rev ? ' <span class="mono">rev ' + esc(String(t.rev).slice(0, 12)) + "</span>" : "";
    const buildStatus = t.buildStatus ? '<div class="note">' + esc(t.buildStatus) + "</div>" : "";
    const detail = (t.path ? '<span class="mono">' + esc(t.path) + "</span>"
      : '<span class="note">' + esc(t.instructions || t.provenance || "") + "</span>") + rev + buildStatus;
    rows.push("<tr><td><strong>" + esc(name) + "</strong></td><td>" + badge(t.status) +
      "</td><td>" + esc(t.version || "—") + '</td><td class="mono">' + esc(t.sha256 || "—") +
      "</td><td>" + detail + "</td></tr>");
  });
  document.getElementById("prov-body").innerHTML = rows.join("");
  document.getElementById("prov-summary").textContent = avail + " measured · " + (Object.keys(DATA.manifest.tools).length - avail) + " unavailable/reference-only";
}
function metricOf(cell, key) {
  const v = cell ? cell[key] : null;
  return (v === null || v === undefined) ? null : Number(v);
}
function renderChart() {
  const spec = METRICS.find(function (m) { return m[0] === state.metric; });
  const rows = ORDER.map(function (l) {
    const cell = DATA.cells[state.workload] ? DATA.cells[state.workload][l] : null;
    return {lang: l, cell: cell, value: metricOf(cell, state.metric)};
  });
  const max = rows.reduce(function (a, r) { return r.value !== null && r.value > a ? r.value : a; }, 0);
  const as = DATA.results.adapter_attempt_summary || {};
  document.getElementById("chart-note").textContent =
    state.workload + " · " + spec[1] + " · live adapter attempts: " + (as.verified || 0) + "/" + (as.attempted || 0) + " verified (see §3)";
  document.getElementById("chart").innerHTML = rows.map(function (r) {
    const pct = (r.value !== null && max > 0) ? Math.max(1, Math.round(100 * r.value / max)) : 0;
    const st = r.cell ? r.cell.status : null;
    const isRef = st === "reference_only_toolchain_unavailable" || st === "unavailable" || st === "unavailable_compiler";
    const valText = r.value !== null ? fmt(r.value, spec[2]) : (isRef ? "reference only" : "—");
    return '<div class="bar-item"><div class="bar-name">' + esc(LANG_LABELS[r.lang]) +
      '</div><div class="bar-track"><div class="bar-fill' + (isRef ? " ref" : "") +
      '" style="width:' + pct + '%"></div></div><div class="bar-val">' + valText + "</div></div>";
  }).join("");
}
function renderMetrics() {
  const rows = [];
  WORKLOADS.forEach(function (w) {
    ORDER.forEach(function (l) {
      const c = DATA.cells[w] ? DATA.cells[w][l] : null;
      if (!c) return;
      rows.push("<tr><td>" + esc(w) + "</td><td>" + esc(LANG_LABELS[l]) + "</td><td>" + badge(c.status) +
        '</td><td class="num">' + fmt(c.checkMs, 1) + '</td><td class="num">' + fmt(c.bundleMs, 1) +
        '</td><td class="num">' + fmt(c.bundleBytes, 0) + '</td><td class="num">' + fmt(c.circuitCount, 0) +
        '</td><td class="num">' + fmt(c.wires, 0) + '</td><td class="num">' + fmt(c.bodySteps, 0) +
        '</td><td class="num">' + fmt(c.publicInputs, 0) + '</td><td class="num">' + fmt(c.zkirBytes, 0) +
        '</td><td class="num">' + fmt(c.bzkirBytes, 0) + "</td></tr>");
    });
  });
  document.getElementById("metrics-body").innerHTML = rows.join("");
  document.getElementById("proving-note").textContent =
    "Live proving: see §3 (adapterAttempts in results.json) — every vector attempted in this run; "
    "Compact rows above are live compactc compiles when status is compiled_bundle.";
}
function renderProving() {
  const as = DATA.results.adapter_attempt_summary || {};
  const codes = Object.keys(as.errorCodes || {}).map(function (k) { return k + ": " + as.errorCodes[k]; }).join(" · ");
  document.getElementById("proving-summary").textContent =
    (as.attempted || 0) + " attempted · " + (as.verified || 0) + " verified · " +
    (as.withProofBytes || 0) + " with proof bytes" + (codes ? " · " + codes : "");
  const rows = (DATA.results.adapter_attempts || []).map(function (a) {
    const res = a.exitCode === 0 ? '<span class="badge-ok">verified</span>'
      : '<span class="badge-na">' + esc(a.errorCode || "rejected") + "</span>";
    return "<tr><td>" + esc(a.workload) + "</td><td>" + esc(LANG_LABELS[a.language] || a.language) +
      "</td><td>" + esc(a.vectorId) + "</td><td>" + esc(a.expected) +
      '</td><td class="num">' + fmt(a.ms, 1) + "</td><td>" + res +
      '</td><td class="mono">' + esc(a.errorCode || "—") +
      '</td><td class="num">' + fmt(a.proofBytes, 0) + "</td></tr>";
  });
  document.getElementById("proving-body").innerHTML =
    rows.join("") || '<tr><td colspan="8" class="note">No live adapter attempts recorded (adapter unavailable in bench run).</td></tr>';
  const c = DATA.results.certified_commit_proof;
  document.getElementById("certified-note").textContent = c
    ? "Certified PURE-HASH-COMMITMENT/commit attempt (in-run compile + live adapter): status=" + c.status +
      ", adapter exit=" + c.adapterExitCode + ", prove+verify=" + fmt(c.proveAndVerifyMs, 1) +
      " ms, errorCode=" + (c.errorCode || "—") + ", proofBytes=" + fmt(c.proofBytes, 0) +
      (c.outputTail ? " · output: " + c.outputTail : "")
    : "Certified commit attempt: not recorded in this bench run.";
}
const builtRows = {};
function buttonRow(elId, items, active, onClick, groupLabel) {
  const el = document.getElementById(elId);
  el.setAttribute("role", "group");
  if (groupLabel) el.setAttribute("aria-label", groupLabel);
  let built = builtRows[elId];
  if (!built) {
    built = {};
    el.innerHTML = "";
    items.forEach(function (it) {
      const b = document.createElement("button");
      b.type = "button"; b.className = "btn"; b.textContent = it.label;
      b.dataset.key = it.key;
      b.setAttribute("aria-pressed", "false");
      b.addEventListener("click", function () { onClick(it.key); });
      el.appendChild(b);
      built[it.key] = b;
    });
    builtRows[elId] = built;
  }
  items.forEach(function (it) {
    const b = built[it.key];
    const on = it.key === active;
    b.classList.toggle("active", on);
    b.setAttribute("aria-pressed", String(on));
  });
}
function renderSources() {
  document.querySelectorAll(".src-panel").forEach(function (p) {
    const show = p.getAttribute("data-w") === state.srcWorkload && p.getAttribute("data-lang") === state.srcLang;
    p.classList.toggle("hidden", !show);
  });
  buttonRow("src-workload-controls", WORKLOADS.map(function (w) { return {key: w, label: w}; }), state.srcWorkload,
    function (k) { state.srcWorkload = k; renderSources(); }, "Source workload");
  buttonRow("src-lang-controls", ORDER.map(function (l) { return {key: l, label: LANG_LABELS[l]}; }), state.srcLang,
    function (k) { state.srcLang = k; renderSources(); }, "Source language");
}
function renderParity() {
  const sel = document.getElementById("parity-filter");
  const current = sel.value || "all";
  sel.innerHTML = "";
  sel.appendChild(new Option("All workloads", "all"));
  WORKLOADS.forEach(function (w) { sel.appendChild(new Option(w, w)); });
  sel.value = current;
  const ps = DATA.results.parity_summary || {};
  document.getElementById("parity-summary").textContent =
    "Mode: " + (DATA.results.parity_mode || "unknown") + " · " + (ps.passed || 0) + "/" + (ps.executed || 0) +
    " executed passed · " + (ps.notExecuted || 0) + " not executed (excluded from denominator, never counted as passes).";
  const rows = DATA.parity.filter(function (p) { return current === "all" || p.workload === current; })
    .map(function (p) {
      let res;
      if (p.pass === true) res = '<span class="badge-ok">pass</span>';
      else if (p.pass === false) res = '<span class="badge-no">fail</span>';
      else res = '<span class="badge-na">not executed</span>';
      return "<tr><td>" + esc(p.workload) + "</td><td>" + esc(LANG_LABELS[p.language] || p.language) +
        "</td><td>" + esc(p.vectorId) + "</td><td>" + esc(p.expected) + "</td><td>" + esc(p.actual || "—") +
        "</td><td>" + res + '</td><td class="note">' + esc(p.basis || "") + "</td></tr>";
    });
  document.getElementById("parity-body").innerHTML = rows.join("");
}
function renderControls() {
  buttonRow("metric-controls", METRICS.map(function (m) { return {key: m[0], label: m[1]}; }), state.metric,
    function (k) { state.metric = k; renderControls(); renderChart(); }, "Metric");
  buttonRow("workload-controls", WORKLOADS.map(function (w) { return {key: w, label: w}; }), state.workload,
    function (k) { state.workload = k; renderControls(); renderChart(); }, "Workload");
}
function init() {
  renderKpis(); renderProvenance(); renderControls(); renderChart(); renderMetrics(); renderProving(); renderSources(); renderParity();
  document.getElementById("parity-filter").addEventListener("change", renderParity);
}
if (document.readyState === "loading") { document.addEventListener("DOMContentLoaded", init); } else { init(); }
</script>
</body>
</html>
"""


def self_test() -> int:
    ok = True

    def check(cond, label):
        nonlocal ok
        print(f"[{'PASS' if cond else 'FAIL'}] {label}")
        ok = ok and bool(cond)

    for name in ("manifest.json", "results.json"):
        p = BENCH / name
        check(p.is_file() and p.stat().st_size > 0, f"{name} exists and non-empty")
    try:
        data = collect_data()
    except Exception as e:  # noqa: BLE001
        check(False, f"collect_data parses bench JSON ({e})")
        return 1
    check(bool(data["manifest"].get("tools")), "manifest tools present")
    check(len(data["cells"]) == len(WORKLOADS), "cells cover all 4 workloads")
    for w in WORKLOADS:
        for lang, _label, _b in LANGS:
            src = data["sources"][w][lang]
            check(len(src["text"].strip()) > 0, f"{w}/{lang} source non-empty")
            check(bool(data["cells"].get(w, {}).get(lang)), f"{w}/{lang} cell present")
    check(len(data["parity"]) > 0, "parity rows present")
    res = data["results"]
    check("adapter_attempts" in res and "adapter_attempt_summary" in res
          and "certified_commit_proof" in res, "live proving payload keys present")
    summ = res.get("adapter_attempt_summary")
    if summ and summ.get("attempted"):
        check(summ["attempted"] == len(res["adapter_attempts"]),
              "adapter attempt summary count matches attempts list")
        check(all(("ms" in a and "errorCode" in a and "proofBytes" in a)
                  for a in res["adapter_attempts"]),
              "every adapter attempt carries ms/errorCode/proofBytes fields")
        cert = res.get("certified_commit_proof")
        check(bool(cert) and "status" in cert, "certified commit attempt recorded")
    compact_cells = [data["cells"][w]["compact"] for w in WORKLOADS if "compact" in data["cells"].get(w, {})]
    check(len(compact_cells) == len(WORKLOADS), "compact cell present for every workload")
    page = render_html(data)
    check("__SHOOTOUT_JSON__" not in page and "__SOURCE_TABS__" not in page, "template tokens replaced")
    check("<script>" in page and "</html>" in page, "HTML structure present")
    check(page.count('class="src-panel') == len(WORKLOADS) * len(LANGS), f"{len(WORKLOADS) * len(LANGS)} source panels rendered")
    check('id="proving-body"' in page and "renderProving" in page, "live proving section rendered")
    try:
        m = re.search(r"const DATA = (\{.*?\});\nconst LANG_LABELS", page, re.DOTALL)
        check(m is not None, "embedded JSON assignment present")
        if m:
            json.loads(m.group(1).replace("<\\/", "</"))
            check(True, "embedded JSON parses")
    except Exception as e:  # noqa: BLE001
        check(False, f"embedded JSON parses ({e})")
    check("__CSP_SCRIPT_HASH__" not in page, "CSP hash placeholder replaced")
    try:
        csp_m = re.search(r'http-equiv="Content-Security-Policy" content="([^"]*)"', page)
        check(csp_m is not None, "CSP meta present")
        if csp_m:
            csp = csp_m.group(1)
            script_src = re.search(r"script-src ([^;]*)", csp)
            check(script_src is not None and "'unsafe-inline'" not in script_src.group(1), "script-src has no 'unsafe-inline'")
            sm = re.search(r"<script>(.*?)</script>", page, re.DOTALL)
            digest = "'sha256-" + base64.b64encode(hashlib.sha256(sm.group(1).encode("utf-8")).digest()).decode("ascii") + "'"
            check(sm is not None and digest in csp, "CSP sha256 hash matches inline script")
            check("''sha256-" not in csp, "CSP hash token is singly quoted")
    except Exception as e:  # noqa: BLE001
        check(False, f"CSP hash check ({e})")
    check('role="group"' in page and 'aria-label="Metric"' in page, "control groups carry role=group + aria-label")
    check("builtRows" in page and 'aria-pressed' in page, "control buttons preserved with aria-pressed")
    check("@media (max-width: 560px)" in page, "mobile chart stacking rule present")
    check("new Option(" in page, "parity options built with new Option()")
    check("&quot;" in page and "&#39;" in page, "esc() escapes double and single quotes")
    print("self-test:", "OK" if ok else "FAILED")
    return 0 if ok else 1


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--out", type=Path, default=OUT_HTML)
    ap.add_argument("--self-test", action="store_true", help="run focused checks, write nothing")
    args = ap.parse_args()
    if args.self_test:
        return self_test()
    data = collect_data()
    page = render_html(data)
    if "__SHOOTOUT_JSON__" in page or "__SOURCE_TABS__" in page:
        raise ValueError("unreplaced template token")
    args.out.parent.mkdir(parents=True, exist_ok=True)
    args.out.write_text(page, encoding="utf-8")
    ps = data["results"].get("parity_summary") or {}
    print(f"Wrote {args.out} ({len(page):,} bytes, parity {ps.get('passed')}/{ps.get('executed')} "
          f"executed passed, {ps.get('notExecuted')} not executed)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
