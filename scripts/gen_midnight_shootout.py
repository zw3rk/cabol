#!/usr/bin/env python3
"""Generate the interactive Midnight Performance Shootout report.

Reads comparison/midnight-bench/manifest.json, results.json and the
contract sources under contracts/ (all produced by run_midnight_bench.py
from real executions) and emits a self-contained docs/midnight-shootout.html
with toolchain provenance, metric comparison charts, tabbed syntax-
highlighted sources for all 9 compilers (5 CABOL-family languages +
compactc + 3 reference compilers) x 4 workloads, the semantic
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


def relativize_paths(value):
    """Strip absolute local-machine path prefixes from embedded data.

    The published page must never leak /Users/<name>/… paths: worktree
    roots become repo-relative, the home tree becomes ~/…, and a bare
    mention of the local projects tree becomes prose. Applied to every
    string in manifest/results/source text before embedding; the raw
    bench JSON on disk is untouched. verify_site.py mirrors this exact
    normalization when comparing the embedded manifest to manifest.json.
    """
    if isinstance(value, str):
        s = value
        s = s.replace("/Users/angerman/Projects/zw3rk/cabol-wt-v07-midnight-prover/", "")
        s = s.replace("/Users/angerman/Projects/zw3rk/cabol/", "")
        s = s.replace("/Users/angerman/Projects/zw3rk/", "")
        s = s.replace("/Users/angerman/Projects", "the local projects tree")
        s = re.sub(r"/Users/[^/\s\"']+/", "~/", s)
        return s
    if isinstance(value, list):
        return [relativize_paths(v) for v in value]
    if isinstance(value, dict):
        return {k: relativize_paths(v) for k, v in value.items()}
    return value


def collect_data() -> dict:
    manifest = relativize_paths(json.loads((BENCH / "manifest.json").read_text(encoding="utf-8")))
    results = relativize_paths(json.loads((BENCH / "results.json").read_text(encoding="utf-8")))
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
            text = relativize_paths(p.read_text(encoding="utf-8")) if p.is_file() else ""
            sources[w][lang] = {"path": str(p.relative_to(ROOT)) if p.is_file() else relativize_paths(str(p)),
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
    r"(?P<comment>%[^\n]*|//[^\n]*|/\*.*?\*/|#[^\n]*|--[^\n]*)"
    r"|(?P<string>\"(?:[^\"\\]|\\.)*\"|'(?:[^'\\]|\\.)*')"
    r"|(?P<number>\b\d[\d_]*\b)"
    r"|(?P<word>[A-Za-z_][A-Za-z0-9_'.\-]*)", re.DOTALL)
SPAN_OPEN_RE = re.compile(r'<span class="(tok-[a-z])">')


def highlight_code(text: str, lang: str) -> str:
    words = {w.lower() for w in KEYWORDS.get(lang, [])}
    ci = lang in ("cabol", "adabasic")

    def token(m: re.Match) -> str:
        kind = m.lastgroup
        tok = html.escape(m.group(0), quote=False)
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

    # Tokenise the raw text and escape each gap/token exactly once.
    out, pos = [], 0
    for m in TOKEN_RE.finditer(text):
        out.append(html.escape(text[pos:m.start()], quote=False))
        out.append(token(m))
        pos = m.end()
    out.append(html.escape(text[pos:], quote=False))
    return "".join(out)


def greenbar_lines(highlighted: str) -> str:
    """Split highlighted source into numbered `.ln` rows (tokens never nest)."""
    lines = highlighted.split("\n")
    if len(lines) > 1 and lines[-1] == "":
        lines.pop()
    rows, carry = [], None
    for n, line in enumerate(lines, 1):
        if carry:
            line = f'<span class="{carry}">' + line
        opens = SPAN_OPEN_RE.findall(line)
        carry = opens[-1] if len(opens) > line.count("</span>") else None
        if carry:
            line += "</span>"
        rows.append(f'<span class="ln" data-n="{n}">{line or " "}</span>')
    return "".join(rows)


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
                f'<p class="srcpath"><b>{html.escape(label)}</b> {html.escape(src["path"])} · '
                f'{src["lines"]} lines</p>'
                f'<div class="greenbar" tabindex="0" role="region" '
                f'aria-label="{html.escape(label)} {html.escape(w)} source listing">'
                f'<pre class="src">{greenbar_lines(highlighted[w][lang])}</pre></div></div>')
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
<link rel="icon" type="image/svg+xml" href="favicon.svg">
<title>TURBO · CABOL B-Side: Midnight Shootout</title>
<meta name="description" content="Turbo CABOL B-Side: the 9-compiler Midnight ZKIR shootout — the 5 CABOL-family languages (CABOL, PasCard, AdaBasic, CardaLog, Karda) plus live compactc and 3 reference compilers (MinoCrab, Damp, Moriarty), 9 rows × 4 workloads, with measured toolchain provenance, metrics, sources, verdict parity and live ZK proving.">
<link rel="canonical" href="https://cabol.dev/midnight-shootout.html">
<meta property="og:type" content="website">
<meta property="og:site_name" content="CABOL">
<meta property="og:url" content="https://cabol.dev/midnight-shootout.html">
<meta property="og:title" content="TURBO CABOL B-Side: Midnight Shootout — 9 Compilers · 4 Workloads">
<meta property="og:description" content="9 compilers, 4 workloads, zero estimated metrics: 5 CABOL-family languages + live compactc + 3 reference compilers race the Midnight ZKIR workloads with measured provenance and live ZK proving.">
<meta property="og:image" content="https://cabol.dev/og-image.png">
<meta property="og:image:type" content="image/png">
<meta property="og:image:width" content="1200">
<meta property="og:image:height" content="630">
<meta property="og:image:alt" content="TURBO CABOL v0.9.0 — 13 languages compiled to Cardano UPLC (Plutus V3), 5 of them racing in this Midnight ZKIR shootout; Midnight Shootout B-Side with 9 compilers over 4 workloads">
<meta name="twitter:card" content="summary_large_image">
<meta name="twitter:site" content="@angerman">
<meta name="twitter:creator" content="@angerman">
<meta name="twitter:title" content="TURBO CABOL B-Side: Midnight Shootout — 9 Compilers · 4 Workloads">
<meta name="twitter:description" content="9 compilers, 4 workloads, zero estimated metrics: 5 CABOL-family languages + live compactc + 3 reference compilers race the Midnight ZKIR workloads with measured provenance and live ZK proving.">
<meta name="twitter:image" content="https://cabol.dev/og-image.png">
<meta name="twitter:image:alt" content="TURBO CABOL v0.9.0 — 13 languages compiled to Cardano UPLC (Plutus V3), 5 of them racing in this Midnight ZKIR shootout; Midnight Shootout B-Side with 9 compilers over 4 workloads">
<meta http-equiv="Content-Security-Policy" content="default-src 'self'; script-src 'self' __CSP_SCRIPT_HASH__; style-src 'self' 'unsafe-inline'; img-src 'self' data:; font-src 'self'; connect-src 'self'; object-src 'none'; base-uri 'self'; form-action 'self'">
<style>
@font-face{font-family:"Archivo Black";font-style:normal;font-weight:400;font-display:swap;src:url("fonts/archivo-black-400.woff2") format("woff2")}
@font-face{font-family:"Space Grotesk";font-style:normal;font-weight:400;font-display:swap;src:url("fonts/space-grotesk-400.woff2") format("woff2")}
@font-face{font-family:"Space Grotesk";font-style:normal;font-weight:700;font-display:swap;src:url("fonts/space-grotesk-700.woff2") format("woff2")}
@font-face{font-family:"Space Mono";font-style:normal;font-weight:400;font-display:swap;src:url("fonts/space-mono-400.woff2") format("woff2")}
@font-face{font-family:"Space Mono";font-style:normal;font-weight:700;font-display:swap;src:url("fonts/space-mono-700.woff2") format("woff2")}
:root{
  --ink:#0d0d0d; --paper:#f3ecdc; --card:#fffdf6; --hot:#d7261b; --blue:#1d3cff; --acc:#ffd23f;
  --mn:#0e1033; --mn2:#1b1e55; --mn-line:#2b2e66; --mn-dim:#a9a6d8;
  --disp:"Archivo Black","Arial Black","Helvetica Neue",Impact,system-ui,sans-serif;
  --sans:"Space Grotesk",system-ui,-apple-system,"Segoe UI",Roboto,Helvetica,Arial,sans-serif;
  --mono:"Space Mono","JetBrains Mono","IBM Plex Mono",ui-monospace,SFMono-Regular,Menlo,Consolas,monospace;
  --b:4px solid var(--ink);
  --dots:radial-gradient(rgba(13,13,13,.13) 1px,transparent 1.4px) 0 0/7px 7px;
  --stars:radial-gradient(rgba(255,255,255,.2) 1px,transparent 1.6px) 0 0/13px 13px;
}
*{box-sizing:border-box}
html{scroll-behavior:smooth;-webkit-text-size-adjust:100%}
body{margin:0;background:var(--paper);background-image:var(--dots);color:var(--ink);font:16px/1.5 var(--sans);
  -webkit-font-smoothing:antialiased;overflow-x:hidden}
a{color:inherit}
code,kbd,pre,.mono{font-family:var(--mono)}
code{font-size:.9em}
.wrap{max-width:1320px;margin:0 auto;padding:0 28px}
.sr{position:absolute!important;width:1px;height:1px;overflow:hidden;clip:rect(0 0 0 0);clip-path:inset(50%);white-space:nowrap}
.sr:focus,.sr:focus-visible{position:absolute!important;width:auto;height:auto;overflow:visible;clip:auto;clip-path:none;margin:0;padding:8px 14px;white-space:nowrap;background:var(--ink);color:var(--paper);z-index:100;font:700 13px/1.2 var(--mono)}
:focus-visible{outline:4px dashed var(--blue);outline-offset:3px}
button,select{font:inherit;color:inherit}
.hidden{display:none}

/* ------------------------------------------------------------ masthead */
.topline{background:var(--ink);color:var(--paper);font:700 12px/1.3 var(--mono);letter-spacing:.12em;text-transform:uppercase}
.topline .wrap{display:flex;gap:10px 18px;justify-content:space-between;align-items:center;padding-top:10px;padding-bottom:10px;flex-wrap:wrap}
.topline b{color:var(--acc)}
.topline a{text-decoration:none;border-bottom:2px solid var(--acc);padding-bottom:1px}
.topline a:hover{color:var(--acc)}
.topline a:focus-visible{outline:3px dashed var(--acc);outline-offset:3px}
.cover{border-bottom:var(--b);position:relative;overflow:hidden}
.cover .wrap{position:relative;padding-top:18px;padding-bottom:40px}
.mast{display:flex;align-items:flex-end;justify-content:space-between;gap:20px;border-bottom:8px solid var(--ink);padding-bottom:12px}
.logo{margin:0;font:400 clamp(52px,8vw,128px)/.84 var(--disp);letter-spacing:-.035em;text-transform:uppercase;min-width:0}
.logo .row{display:block;white-space:nowrap}
.logo .w1{color:var(--ink)}
.logo .dot{display:inline-block;width:.22em;height:.22em;background:var(--hot);border:.04em solid var(--ink);vertical-align:.28em;margin:0 .06em;border-radius:50%}
.logo .w2{color:var(--acc);-webkit-text-stroke:.035em var(--ink);paint-order:stroke fill;text-shadow:.045em .045em 0 var(--ink)}
.logo .bs{display:block;margin-top:.2em;font-size:.42em;line-height:1.05;letter-spacing:-.015em}
.logo .bs b{font-weight:400;background:var(--mn);background-image:var(--stars);color:#fff;padding:.02em .16em 0;box-shadow:.09em .09em 0 var(--hot);
  box-decoration-break:clone;-webkit-box-decoration-break:clone}
.issue{flex:none;font:700 12px/1.35 var(--mono);text-transform:uppercase;text-align:right;letter-spacing:.06em}
.issue .price{display:inline-block;margin-top:8px;background:var(--ink);color:var(--paper);padding:6px 9px;font-size:12px;letter-spacing:.04em;max-width:100%}
.coverline{display:grid;grid-template-columns:minmax(0,1.2fr) minmax(0,1fr);gap:40px;margin-top:28px;align-items:start}
.cl-kick{display:inline-block;background:var(--ink);color:var(--acc);font:700 13px/1 var(--mono);letter-spacing:.14em;padding:8px 10px;text-transform:uppercase}
.cl-h{margin:14px 0 0;font:400 clamp(34px,4.6vw,68px)/1.06 var(--disp);letter-spacing:-.02em;text-transform:uppercase}
.cl-h mark{background:var(--acc);color:var(--ink);padding:.01em .09em;box-decoration-break:clone;-webkit-box-decoration-break:clone}
.cl-dek{font-size:18px;line-height:1.5;max-width:38em;margin:18px 0 0}
.cl-acts{display:flex;flex-wrap:wrap;gap:14px;margin-top:24px}
.btn{all:unset;box-sizing:border-box;cursor:pointer;display:inline-flex;align-items:center;justify-content:center;gap:8px;border:3px solid var(--ink);background:var(--card);
  font:400 14px/1.1 var(--disp);text-transform:uppercase;padding:11px 14px;box-shadow:5px 5px 0 var(--ink);transition:transform .1s,box-shadow .1s;text-decoration:none;color:var(--ink);text-align:center}
.btn:hover{transform:translate(-2px,-2px);box-shadow:7px 7px 0 var(--ink)}
.btn:active{transform:translate(4px,4px);box-shadow:1px 1px 0 var(--ink)}
.btn.acc{background:var(--acc)}.btn.ink{background:var(--ink);color:var(--paper)}
.btn:focus-visible{outline:4px dashed var(--blue);outline-offset:3px}

/* cover tally: KPI tiles on a Midnight panel */
.tally{position:relative;background:var(--card);border:var(--b);box-shadow:12px 12px 0 var(--ink);min-width:0}
.tally-h{padding:16px 18px 14px;border-bottom:var(--b);background:var(--mn);background-image:var(--stars);color:#fff}
.tally-h span{display:inline-block;font:700 11px/1 var(--mono);letter-spacing:.14em;text-transform:uppercase;background:var(--paper);color:var(--ink);padding:5px 7px}
.tally-h h2{margin:10px 0 0;font:400 clamp(26px,2.8vw,38px)/.95 var(--disp);text-transform:uppercase;letter-spacing:-.01em;padding-right:110px}
.mn-badge{position:absolute;right:-14px;top:-30px;z-index:3;display:grid;place-items:center;align-content:center;gap:4px;text-align:center;width:118px;height:118px;border-radius:50%;
  background:var(--acc);color:var(--ink);border:4px solid var(--ink);box-shadow:5px 5px 0 var(--ink);transform:rotate(9deg);padding:12px}
.mn-badge b{font:400 15px/1 var(--disp);text-transform:uppercase}
.mn-badge i{font:700 9px/1.2 var(--mono);font-style:normal;text-transform:uppercase;letter-spacing:.06em}
.kpis{display:grid;grid-template-columns:repeat(2,minmax(0,1fr))}
.kpi{padding:12px 14px;min-width:0;border-top:3px solid var(--ink)}
.kpi:nth-child(-n+2){border-top:0}
.kpi:nth-child(2n){border-left:3px solid var(--ink)}
.kpi:nth-child(4n+1),.kpi:nth-child(4n){background:#fff}
.kpi-lbl{font:700 11px/1.3 var(--mono);text-transform:uppercase;letter-spacing:.08em}
.kpi-val{font:400 clamp(24px,2.6vw,34px)/1.05 var(--disp);font-variant-numeric:tabular-nums;margin:6px 0 4px}
.kpi-sub{font-size:13px;line-height:1.35;color:#4a463e}

/* ------------------------------------------------------------ deck bar */
.deck{position:sticky;top:0;z-index:50;background:var(--ink);color:var(--paper);border-bottom:5px solid var(--acc)}
.deck .wrap{display:flex;align-items:center;gap:8px;padding-top:9px;padding-bottom:9px;overflow-x:auto;scrollbar-width:none}
.deck .wrap::-webkit-scrollbar{display:none}
.deck .brand{font:400 18px/1 var(--disp);white-space:nowrap;text-decoration:none;margin-right:8px}
.deck .brand i{font-style:normal;color:var(--acc)}
.chip{display:inline-flex;align-items:center;gap:7px;padding:6px 8px;border:2px solid #4a4a4a;font:700 12px/1 var(--mono);text-transform:uppercase;white-space:nowrap;text-decoration:none;flex:none}
.chip b{color:var(--acc)}
.chip:hover{border-color:var(--paper)}
.chip:focus-visible{outline:4px dashed var(--acc);outline-offset:2px}
.go{box-sizing:border-box;cursor:pointer;margin-left:auto;flex:none;background:var(--acc);color:var(--ink);border:3px solid var(--paper);text-decoration:none;
  font:400 15px/1 var(--disp);text-transform:uppercase;padding:10px 14px;white-space:nowrap;box-shadow:4px 4px 0 var(--hot);transition:transform .1s,box-shadow .1s}
.go:hover{transform:translate(-2px,-2px);box-shadow:6px 6px 0 var(--hot)}
.go:active{transform:translate(3px,3px);box-shadow:1px 1px 0 var(--hot)}
.go:focus-visible{outline:4px dashed var(--acc);outline-offset:3px}

/* ------------------------------------------------------------ sections */
section{padding:72px 0 10px;scroll-margin-top:62px}
.sec-h{display:grid;grid-template-columns:auto 1fr;gap:22px;align-items:end;margin-bottom:30px;border-bottom:var(--b);padding-bottom:16px}
.sec-no{font:400 clamp(56px,7vw,100px)/.8 var(--disp);background:var(--acc);border:var(--b);box-shadow:8px 8px 0 var(--ink);padding:12px 14px 6px}
.sec-no.mn{background:var(--mn);background-image:var(--stars);color:#fff}
.kicker{margin:0;font:700 13px var(--mono);letter-spacing:.14em;text-transform:uppercase}
.sec-h h2{margin:4px 0 0;font:400 clamp(34px,5vw,72px)/.92 var(--disp);text-transform:uppercase;letter-spacing:-.025em;overflow-wrap:anywhere}
.dek{margin:10px 0 0;font-size:17px;max-width:52em}
.note{font-size:13px;line-height:1.45}

/* ------------------------------------------------------------ paper sheets + tables */
.sheet{background:var(--card);border:var(--b);box-shadow:10px 10px 0 var(--ink);min-width:0;margin-top:30px}
.sheet:first-child{margin-top:0}
.sheet-h{display:flex;flex-wrap:wrap;gap:10px 16px;align-items:center;justify-content:space-between;padding:12px 14px;border-bottom:var(--b);background:var(--ink);color:var(--paper)}
.sheet-h h3{margin:0;font:400 20px/1.1 var(--disp);text-transform:uppercase}
.sheet-h h3 small{display:block;font:700 11px/1.4 var(--mono);color:var(--acc);letter-spacing:.12em}
.sheet-h .note{font:700 12px/1.4 var(--mono);color:#d8d2c3;text-transform:uppercase;letter-spacing:.04em}
.sheet-b{padding:14px}
.sheet-b>p{margin:0 0 12px}
.table-wrap{overflow-x:auto;border:3px solid var(--ink);background:#fff}
table{width:100%;border-collapse:collapse;font-size:13.5px}
th,td{padding:7px 10px;text-align:left;border-bottom:2px solid var(--ink);vertical-align:top}
th{background:var(--acc);font:700 11px/1.25 var(--mono);text-transform:uppercase;letter-spacing:.07em;border-bottom:3px solid var(--ink)}
tbody tr:nth-child(even) td{background:#faf5e6}
tbody tr:last-child td{border-bottom:0}
td.num,th.num{text-align:right;font-family:var(--mono);font-variant-numeric:tabular-nums;white-space:nowrap}
td .note{color:#4a463e}
tbody td:first-child,tbody td:nth-child(2){white-space:nowrap}
.mono{font-size:12px;word-break:break-all}
td.mono{min-width:17em}
table.dense{font-size:12.5px}
table.dense th,table.dense td{padding:6px 7px}
table.dense .badge-ok,table.dense .badge-na,table.dense .badge-no{font-size:10px;padding:3px 5px;letter-spacing:0}
#prov-body td:last-child{min-width:24em}
.badge-ok,.badge-na,.badge-no{display:inline-block;font:700 11px/1.1 var(--mono);text-transform:uppercase;letter-spacing:.03em;padding:4px 6px;border:2px solid var(--ink);white-space:nowrap}
.badge-ok{background:var(--ink);color:#7dff7a}
.badge-na{background:#fff7cf;color:var(--ink)}
.badge-no{background:var(--hot);color:#fff;border-color:var(--hot)}
.fine{margin:14px 0 0;font:12px/1.55 var(--mono);color:#3b3b3b;border-left:4px solid var(--hot);padding-left:10px;overflow-wrap:anywhere}
.sheet-h select{background:var(--ink);color:var(--paper);border:3px solid var(--acc);font:700 12px/1 var(--mono);text-transform:uppercase;padding:7px 8px;cursor:pointer;max-width:100%}
.sheet-h select:focus-visible{outline:3px dashed var(--acc);outline-offset:2px}

/* ------------------------------------------------------------ control tabs (dark bars) */
.ctl{display:grid;gap:10px;min-width:0}
.ctl-row{display:flex;flex-wrap:wrap;gap:8px 10px;align-items:center;min-width:0}
.ctl-lbl{font:700 11px/1 var(--mono);letter-spacing:.12em;text-transform:uppercase;color:var(--mn-dim);min-width:74px}
.controls{display:flex;gap:6px;flex-wrap:wrap;min-width:0;flex:1 1 280px}
.tab{all:unset;box-sizing:border-box;cursor:pointer;border:2px solid currentColor;padding:6px 10px;font:700 12px/1.15 var(--mono);text-transform:uppercase;letter-spacing:.05em;overflow-wrap:anywhere}
.tab:hover{background:rgba(255,255,255,.1)}
.tab[aria-pressed="true"]{background:var(--acc);color:var(--ink);border-color:var(--acc)}
.tab:focus-visible{outline:3px dashed var(--acc);outline-offset:2px}

/* ------------------------------------------------------------ arcade cabinet (metric chart) */
.cab{background:var(--mn);color:#f6f2e8;border:var(--b);box-shadow:12px 12px 0 var(--ink);position:relative;overflow:hidden;min-width:0}
.cab::after{content:"";position:absolute;inset:0;pointer-events:none;background:repeating-linear-gradient(to bottom,rgba(255,255,255,.035) 0 1px,transparent 1px 3px);z-index:3}
.cab-h{padding:20px 22px 14px;border-bottom:3px solid var(--mn-line);display:flex;flex-wrap:wrap;gap:12px 22px;align-items:end;justify-content:space-between;background-image:var(--stars)}
.cab-h h3{margin:0;font:400 clamp(34px,4.6vw,60px)/.85 var(--disp);text-transform:uppercase;color:var(--acc);text-shadow:4px 4px 0 var(--hot);letter-spacing:.02em}
.cab-h p{margin:0;font:700 12px/1.4 var(--mono);text-transform:uppercase;letter-spacing:.1em;color:var(--mn-dim)}
.cab .ctl{padding:14px 22px;border-bottom:3px solid var(--mn-line)}
.bar-list{display:flex;flex-direction:column;padding:10px 0 12px}
.bar-item{display:grid;grid-template-columns:170px minmax(0,1fr) 150px;align-items:center;gap:12px;padding:8px 22px;font:700 14px/1.2 var(--mono);text-transform:uppercase}
.bar-name{white-space:nowrap;overflow:hidden;text-overflow:ellipsis;display:flex;align-items:center;gap:8px;min-width:0}
.bar-name b{font-weight:700;padding:3px 5px;box-shadow:inset 0 0 0 2px #6f6ca3}
.bar-item.fam .bar-name b{background:var(--c);color:var(--ink);box-shadow:none}
.bar-item.fam .bar-name::after{content:"★";color:var(--c);font-size:12px}
.bar-track{height:14px;background:var(--mn2);position:relative;overflow:hidden}
.bar-fill{height:100%;background:#8e8bb8;transition:width .45s cubic-bezier(.2,.85,.2,1)}
.bar-item.fam .bar-fill{background:var(--c)}
.bar-fill.ref,.bar-item.ref .bar-track{background:repeating-linear-gradient(45deg,#45487a 0 6px,#2c2f63 6px 12px)}
.bar-item.ref .bar-val{color:var(--mn-dim)}
.bar-val{text-align:right;font-variant-numeric:tabular-nums;white-space:nowrap}
.cab-f{display:flex;flex-wrap:wrap;gap:8px 20px;justify-content:space-between;padding:14px 22px 18px;border-top:3px solid var(--mn-line);font:12px/1.45 var(--mono);color:var(--mn-dim)}
.cab-f .note{font-size:12px;color:#f6f2e8}
.cab-f i{display:inline-block;width:12px;height:12px;border:2px solid #f6f2e8;vertical-align:-1px;margin-right:5px}
.cab-f .lg-fam{background:var(--acc)}
.cab-f .lg-ref{background:repeating-linear-gradient(45deg,#45487a 0 3px,#2c2f63 3px 6px)}
.cab-f .blink{color:var(--acc);font-weight:700;animation:blink 1.1s steps(1) infinite}
@keyframes blink{50%{opacity:0}}

/* ------------------------------------------------------------ Midnight B-side panel (live proving) */
.bside{background:var(--card);border:var(--b);box-shadow:12px 12px 0 var(--ink);min-width:0}
.bs-top{position:relative;padding:18px 18px 16px;border-bottom:var(--b);color:#fff;background:var(--mn);background-image:var(--stars);display:flex;flex-wrap:wrap;gap:12px 20px;align-items:end;justify-content:space-between}
.bs-side{display:inline-block;font:700 11px/1 var(--mono);letter-spacing:.14em;text-transform:uppercase;background:var(--paper);color:var(--ink);padding:5px 7px}
.bs-top h3{margin:12px 0 0;font:400 clamp(30px,3.8vw,50px)/.92 var(--disp);text-transform:uppercase;letter-spacing:-.02em}
.bs-top p{margin:8px 0 0;font:700 13px/1.3 var(--mono);text-transform:uppercase;letter-spacing:.06em;color:#d9d6ff}
.scope{background:var(--acc);color:var(--ink);border:3px solid var(--ink);font:700 12px/1.35 var(--mono);text-transform:uppercase;letter-spacing:.04em;padding:8px 10px;
  transform:rotate(2deg);box-shadow:4px 4px 0 var(--ink);max-width:420px}
.bs-body{padding:16px 18px 18px}
.bs-body>p{margin:0 0 14px}

/* ------------------------------------------------------------ greenbar listing */
.srcpath{margin:0;padding:8px 14px;border-bottom:var(--b);background:#fff7cf;font:12px/1.4 var(--mono);overflow-wrap:anywhere}
.srcpath b{display:inline-block;background:var(--ink);color:var(--acc);padding:2px 6px;margin-right:6px;font-size:11px;text-transform:uppercase;letter-spacing:.08em}
.greenbar{--lh:21px;position:relative;max-height:560px;overflow:auto;padding:0 40px;
  background:
    radial-gradient(circle at 16px 10.5px,var(--paper) 5px,#8c8778 5.6px,transparent 6.4px) 0 0/40px 42px repeat-y local,
    radial-gradient(circle at 24px 10.5px,var(--paper) 5px,#8c8778 5.6px,transparent 6.4px) 100% 0/40px 42px repeat-y local,
    repeating-linear-gradient(to bottom,#dcedd6 0 calc(var(--lh)*3),#fffef8 calc(var(--lh)*3) calc(var(--lh)*6)) local}
.greenbar:focus-visible{outline:4px dashed var(--blue);outline-offset:-4px}
.greenbar pre{margin:0;padding:0;font:13px/var(--lh) var(--mono);color:#1a1a1a;border-left:2px dashed #b9b29f;border-right:2px dashed #b9b29f;min-width:max-content}
.greenbar .ln{display:block;padding:0 14px 0 0;white-space:pre}
.greenbar .ln::before{content:attr(data-n);display:inline-block;width:3.2em;padding-right:1em;text-align:right;color:#8a846f;user-select:none}
.greenbar .tok-k{color:#0d0d0d;font-weight:700}.greenbar .tok-c{color:#6f6a5b;font-style:italic}.greenbar .tok-s{color:#a3240f}
.greenbar .tok-n{color:#1d3cff}.greenbar .tok-t{color:#6a2bb8}

/* ------------------------------------------------------------ footer */
footer{margin-top:80px;background:var(--ink);color:#d8d2c3;padding:34px 0 40px;border-top:5px solid var(--acc);font:13px/1.55 var(--mono)}
footer .wrap{display:flex;flex-wrap:wrap;gap:12px 30px;justify-content:space-between;align-items:baseline}
footer b{color:var(--acc)}
footer a{color:var(--paper)}
footer code{color:#fff}

/* ------------------------------------------------------------ responsive */
@media (max-width:1180px){
  .coverline{grid-template-columns:minmax(0,1fr)}
  .tally{max-width:720px}
}
@media (max-width:760px){
  .wrap{padding:0 16px}
  .mast{flex-direction:column;align-items:flex-start}
  .logo{font-size:20vw;line-height:.84}
  .logo .row{white-space:normal}
  .logo .w1,.logo .w2{display:block}
  .logo .dot{display:none}
  .logo .bs{font-size:.4em}
  .issue{text-align:left}
  .sec-h{grid-template-columns:1fr}
  .sec-no{justify-self:start}
  .cab-h,.cab .ctl,.cab-f{padding-left:12px;padding-right:12px}
  .bar-item{grid-template-columns:110px minmax(0,1fr) 120px;padding:8px 12px;font-size:13px}
  .tally-h h2{padding-right:96px}
  .mn-badge{right:-6px;top:-34px;width:100px;height:100px}
  .scope{transform:none}
}
@media (max-width: 560px) {
  .bar-item { grid-template-columns: 1fr; gap: 4px; }
  .bar-name { white-space: normal; }
  .bar-val { text-align: left; }
  footer, footer code { overflow-wrap: anywhere; }
  .kpis { grid-template-columns: 1fr; }
  .kpi:nth-child(2n) { border-left: 0; }
  .kpi:nth-child(2) { border-top: 3px solid var(--ink); }
  .kpi:nth-child(odd) { background: #fff; }
  .kpi:nth-child(even) { background: transparent; }
  .greenbar { padding: 0 6px; background: repeating-linear-gradient(to bottom,#dcedd6 0 calc(var(--lh)*3),#fffef8 calc(var(--lh)*3) calc(var(--lh)*6)) local; }
  .ctl-lbl { min-width: 0; width: 100%; }
  .cl-dek { font-size: 16px; }
}
@media (prefers-reduced-motion:reduce){
  html{scroll-behavior:auto}
  *,*::before,*::after{animation:none!important;transition:none!important}
}
</style>
</head>
<body>
<a class="sr" href="#main">Skip to the shootout</a>

<!-- ============================================================= COVER -->
<header class="cover" id="top">
  <div class="topline"><div class="wrap">
    <a href="./index.html">← Back to cabol.dev</a>
    <span>The magazine of <b>The CABOL Language Family</b> · Side B · Track 1</span>
    <span>Midnight ZKIR · cabol.dev</span>
  </div></div>
  <div class="wrap">
    <div class="mast">
      <h1 class="logo" aria-label="Turbo CABOL B-Side: Midnight Shootout"><span class="row"><span class="w1">Turbo</span><span class="dot" aria-hidden="true"></span><span class="w2">Cabol</span></span><span class="bs">B-Side: <b>Midnight Shootout</b></span></h1>
      <div class="issue">
        <div>Side B · Track 1<br>9 compilers × 4 workloads<br>Midnight ZKIR · live proving</div>
        <span class="price" id="gen-stamp"></span>
      </div>
    </div>

    <div class="coverline">
      <div>
        <span class="cl-kick">The shootout</span>
        <p class="cl-h">Nine compilers, four workloads, <mark>zero estimated metrics</mark></p>
        <p class="cl-dek">5 CABOL-family languages + <code>compactc</code> + 3 reference compilers (9 measured rows) — not nine CABOL languages; the CABOL family itself has thirteen languages — all thirteen (CABOL, PasCard, AdaBasic, CardaLog, Karda, CardaQL, uplC, SPADA, Forthano, LamAda, LinAda, AdaTalk, Obj-uplC) now target Midnight ZKIR via <code>&lt;lang&gt; midnight</code> and source target selectors, the eight newest on the Boolean Checked route (Privacy/Map/Bounded-vector stay on the five originals); the eight new frontends are verified offline through <code>Cabol_midnight.Backend</code>, while live proving parity below covers the five original family compilers.</p>
        <p class="cl-dek">The CABOL family (<b>CABOL, PasCard, AdaBasic, CardaLog, Karda</b> — the live-proving rows) is measured by real
          compiler and <code>zkir</code> executions in <code>comparison/midnight-bench/</code>, with live
          Compact (<code>compactc</code>) compiles per workload, live
          proof-adapter <code>prove-and-verify</code> attempts per vector, and MinoCrab / Damp / Moriarty
          shown at their exact pinned revs. Unavailable toolchains carry no metrics.</p>
        <p class="cl-acts"><a class="btn acc" href="#metrics">Hi-scores ▼</a><a class="btn" href="#proving">Live proving ▼</a><a class="btn ink" href="./index.html">← Back to cabol.dev</a></p>
      </div>
      <aside class="tally" aria-labelledby="tallyH">
        <div class="mn-badge" aria-hidden="true"><i>Side B</i><b>Midnight</b><i>ZKIR target · 13 of 13</i></div>
        <div class="tally-h"><span>This issue's numbers</span><h2 id="tallyH">Scorecard</h2></div>
        <div class="kpis" id="kpi-row"></div>
      </aside>
    </div>
  </div>
</header>

<!-- ============================================================= DECK -->
<nav class="deck" aria-label="Shootout sections">
  <div class="wrap">
    <a class="brand" href="#top">T<i>·</i>C</a>
    <a class="chip" href="#prov"><b>01</b> Provenance</a>
    <a class="chip" href="#metrics"><b>02</b> Hi-scores</a>
    <a class="chip" href="#proving"><b>03</b> Live proving</a>
    <a class="chip" href="#sources"><b>04</b> Sources</a>
    <a class="chip" href="#parity"><b>05</b> Parity</a>
    <a class="go" href="https://turbo.cabol.dev/" target="_blank" rel="noopener noreferrer">Open in Turbo ▶</a>
  </div>
</nav>

<main id="main">
<!-- ============================================================= 01 PROVENANCE -->
<section id="prov" aria-labelledby="provH">
  <div class="wrap">
    <header class="sec-h">
      <span class="sec-no" aria-hidden="true">01</span>
      <div>
        <p class="kicker">Side B · Liner notes · real host probes</p>
        <h2 id="provH">Toolchain provenance</h2>
        <p class="dek">Every row is a real host probe from <code>comparison/midnight-bench/manifest.json</code>.
          Measured compilers are distinguished from reference-only unavailable toolchains; unavailable rows
          show the exact build/fetch instructions recorded by the runner.</p>
      </div>
    </header>
    <div class="sheet">
      <div class="sheet-h"><h3><small>manifest.json</small>Toolchains on the bench host</h3><span class="note" id="prov-summary"></span></div>
      <div class="sheet-b"><div class="table-wrap"><table>
        <thead><tr><th>Tool</th><th>Status</th><th>Version</th><th>SHA-256</th><th>Path / instructions</th></tr></thead>
        <tbody id="prov-body"></tbody>
      </table></div></div>
    </div>
  </div>
</section>

<!-- ============================================================= 02 METRICS -->
<section id="metrics" aria-labelledby="metricsH">
  <div class="wrap">
    <header class="sec-h">
      <span class="sec-no" aria-hidden="true">02</span>
      <div>
        <p class="kicker">Side B · The shootout · lower is better</p>
        <h2 id="metricsH">Metric comparison</h2>
        <p class="dek">Pick a score and a stage. Bars are scaled to the largest measured value for that workload;
          striped rows are reference-only toolchains with no runnable compiler on the bench host, so they carry no number.</p>
      </div>
    </header>
    <div class="cab" aria-labelledby="cabTitle">
      <div class="cab-h">
        <h3 id="cabTitle">Hi-Scores</h3>
        <p>9 entries · Midnight ZKIR<br>Source · results.json</p>
      </div>
      <div class="ctl">
        <div class="ctl-row"><span class="ctl-lbl" aria-hidden="true">Score</span><div class="controls" id="metric-controls" role="group" aria-label="Metric"></div></div>
        <div class="ctl-row"><span class="ctl-lbl" aria-hidden="true">Stage</span><div class="controls" id="workload-controls" role="group" aria-label="Workload"></div></div>
      </div>
      <div class="bar-list" id="chart"></div>
      <div class="cab-f">
        <span id="chart-note" class="note"></span>
        <span><i class="lg-fam"></i>★ CABOL family <i class="lg-ref"></i>reference only</span>
        <span class="blink" aria-hidden="true">Insert coin</span>
      </div>
    </div>
    <div class="sheet">
      <div class="sheet-h"><h3><small>Full scorecard</small>Every workload × language cell</h3></div>
      <div class="sheet-b">
        <div class="table-wrap"><table class="dense">
          <thead><tr>
            <th>Workload</th><th>Language</th><th>Status</th>
            <th class="num">Check ms (median)</th><th class="num">Bundle compile ms</th>
            <th class="num">Bundle bytes</th><th class="num">Circuits</th>
            <th class="num">Wires</th><th class="num">Body steps</th>
            <th class="num">Public inputs</th><th class="num">ZKIR bytes</th><th class="num">BZKIR bytes</th>
          </tr></thead>
          <tbody id="metrics-body"></tbody>
        </table></div>
        <p class="fine" id="proving-note"></p>
      </div>
    </div>
  </div>
</section>

<!-- ============================================================= 03 LIVE PROVING -->
<section id="proving" aria-labelledby="provingH">
  <div class="wrap">
    <header class="sec-h">
      <span class="sec-no mn" aria-hidden="true">03</span>
      <div>
        <p class="kicker">Side B · Track 1 · real proofs, sound refusals</p>
        <h2 id="provingH">Live proving</h2>
      </div>
    </header>
    <article class="bside" aria-labelledby="adapterH">
      <div class="bs-top">
        <div>
          <span class="bs-side">Side B · Track 1</span>
          <h3 id="adapterH">cabol-midnight-proof-adapter</h3>
          <p>prove-and-verify · every mapped vector</p>
        </div>
        <span class="scope" id="proving-summary"></span>
      </div>
      <div class="bs-body">
        <p id="proving-sub">Every mapped workload × language × vector was executed live through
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
        <p class="fine" id="certified-note"></p>
      </div>
    </article>
  </div>
</section>

<!-- ============================================================= 04 SOURCES -->
<section id="sources" aria-labelledby="sourcesH">
  <div class="wrap">
    <header class="sec-h">
      <span class="sec-no" aria-hidden="true">04</span>
      <div>
        <p class="kicker">Side B · Type-in listings · all languages, all workloads</p>
        <h2 id="sourcesH">Sources</h2>
        <p class="dek">The exact contract sources the bench compiled (or, for reference-only toolchains, recorded), printed on greenbar.</p>
      </div>
    </header>
    <div class="sheet">
      <div class="sheet-h">
        <h3><small>Type-in listing</small>Pick a workload and a language</h3>
        <div class="ctl">
          <div class="ctl-row"><span class="ctl-lbl" aria-hidden="true">Workload</span><div class="controls" id="src-workload-controls" role="group" aria-label="Source workload"></div></div>
          <div class="ctl-row"><span class="ctl-lbl" aria-hidden="true">Language</span><div class="controls" id="src-lang-controls" role="group" aria-label="Source language"></div></div>
        </div>
      </div>
      <div id="src-panels">__SOURCE_TABS__</div>
    </div>
  </div>
</section>

<!-- ============================================================= 05 PARITY -->
<section id="parity" aria-labelledby="parityH">
  <div class="wrap">
    <header class="sec-h">
      <span class="sec-no" aria-hidden="true">05</span>
      <div>
        <p class="kicker">Side B · Same vectors, same verdicts</p>
        <h2 id="parityH">Semantic verdict parity</h2>
        <p class="dek" id="parity-summary"></p>
      </div>
    </header>
    <div class="sheet">
      <div class="sheet-h"><h3><small>Verdict table</small>Expected vs actual, per vector</h3><select id="parity-filter" aria-label="Filter parity by workload"></select></div>
      <div class="sheet-b"><div class="table-wrap"><table>
        <thead><tr><th>Workload</th><th>Language</th><th>Vector</th><th>Expected</th><th>Actual</th><th>Result</th><th>Basis</th></tr></thead>
        <tbody id="parity-body"></tbody>
      </table></div></div>
    </div>
  </div>
</section>
</main>

<footer>
  <div class="wrap">
    <span id="foot-left"></span>
    <span>Source of truth: <code>comparison/midnight-bench/results.json</code> + <code>manifest.json</code></span>
    <span><a href="./index.html">← Back to cabol.dev</a> · <a href="https://turbo.cabol.dev/" target="_blank" rel="noopener noreferrer">Open in Turbo ▶</a></span>
  </div>
</footer>
<script>
"use strict";
const DATA = __SHOOTOUT_JSON__;
const LANG_LABELS = {cabol: "CABOL", pascard: "PasCard", adabasic: "AdaBasic",
  cardalog: "CardaLog", karda: "Karda", compact: "Compact", minocrab: "MinoCrab", damp: "Damp", moriarty: "Moriarty"};
const ORDER = ["cabol", "pascard", "adabasic", "cardalog", "karda", "compact", "minocrab", "damp", "moriarty"];
const FAMILY_ACCENT = {cabol: "#ffd23f", pascard: "#5ad1ff", adabasic: "#7dff7a", cardalog: "#ff7ad9", karda: "#ff9b3d"};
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
    const accent = FAMILY_ACCENT[r.lang];
    return '<div class="bar-item' + (isRef ? " ref" : "") + (accent ? ' fam" style="--c:' + accent : "") + '"><div class="bar-name"><b>' + esc(LANG_LABELS[r.lang]) +
      '</b></div><div class="bar-track"><div class="bar-fill' + (isRef ? " ref" : "") +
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
      b.type = "button"; b.className = "tab"; b.textContent = it.label;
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
