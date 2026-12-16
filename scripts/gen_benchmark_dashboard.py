#!/usr/bin/env python3
"""Generate self-contained interactive Benchmark & Corpus Progress Dashboard.

Benchmark panels read the saved ecosystem and V3 family results
from the named git revisions, plus — when the Step 3 dual-track files are
present — current-tree checked O3/O1 and O3 --unchecked snapshots. Only the
five family rows vary by level. Corpus
panels show *recorded ledger labels* (FAITHFUL / PARTIAL / RECORDED GAP) read
from the ledger files at each named git revision; the union counts only IDs
present in every language's ledger at that revision. Counts are derived from
git, never from constants in this file.

Usage:
    python3 scripts/gen_benchmark_dashboard.py [--overlay RESULTS.json] [--out PATH]
    python3 scripts/gen_benchmark_dashboard.py --self-test

An overlay is off by default. When ``--overlay`` is given it must exist,
is announced on stderr and in the dashboard provenance, and records exactly
which cells it replaced or added.
"""

from __future__ import annotations

import argparse
import hashlib
import json
import subprocess
import sys
from datetime import datetime, timezone
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUT_HTML = ROOT / "docs" / "benchmark-dashboard.html"
BENCH_RESULTS = "comparison/v3-bench/results/results.json"

# Canonical benchmark snapshots in chronological order:
# (label, short_label, git_ref). Data is git-show'n from that ref, not read
# from any working tree.
ECOSYSTEM_REF = "29f3fccce"
BENCH_SNAPSHOTS = [
    ("Wave 3b · Pre-SOP Baseline", "Wave 3b", "6e81854b1"),
    ("Wave 4a · CIP-85 / SOP / DropList", "Wave 4a", "b160669e4"),
    ("Ecosystem · All 12 Plutus V3 Compilers", "12/12 Eco", ECOSYSTEM_REF),
]

# Both builds and all seven references use the same canonical TxOut vectors.
WAVE_REF = "4bd2b96d1"
MINT_REF = "76016699d"
DECODE_REF = "8efdf9a25"
SIZE_REF = "058da51c8"
CALL_REF = "d0cb7ab64"
REFRESH_REF = "176ae36da"
PERF_REF = "8b21d5a4e"
POLICY_REF = "698752e50"
SIGNER_REF = "c4075efef"
EXTERNAL = "comparison/v3-bench/results/wave4e/external.json"
WAVE_RUNS = [
    ("Unified IR", WAVE_REF, "before"),
    ("Wave 4e", WAVE_REF, "after"),
    ("Mint folds", MINT_REF, "after"),
    ("Decoders", DECODE_REF, "after"),
    ("Folds and widths", SIZE_REF, "after"),
    ("Calls and reductions", CALL_REF, "after"),
    ("New compilers", REFRESH_REF, "after"),
    ("v0.3 optimizer", PERF_REF, "after"),
    ("Policy filters", POLICY_REF, "after"),
    ("Data signers", SIGNER_REF, "after"),
]
FAMILY = {"cabol", "adabasic", "pascard", "karda", "cardalog"}


# Corpus milestones are (wave, git_ref) only; every count is derived from the
# ledger blobs at that revision.
CORPUS_MILESTONES = [
    ("v0.1.0", "v0.1.0"),
    ("Wave 3a", "f11199e2f"),
    ("Wave 3c", "5ce138524"),
    ("Wave 3d", "52535a2ce"),
    ("Wave 3e", "5c9020431"),
    ("Wave 3f", "bbb747035"),
    ("Wave 4c", "9125f8a3f"),
    ("Dec 12", "fbf3d0cb0"),
    ("Wave 4e", "f2ac9976e"),
]

# Ledger locations at a revision (see review evidence ledgers.py): the three
# sibling ledgers live directly under the corpus root, CardaLog's ledger is
# under test/, and CABOL's records are under examples/.
CORPUS_ROOT = "corpus-idiomatic/cardano-2026-08-29"
CARDALOG_LEDGER = "test/cardalog/corpus_ledger_r29.jsonl"
CABOL_LEDGER = "examples/corpus-idiomatic/cardano-2026-08-29/cabol-ledger/records.jsonl"
CORPUS_LANGS = ("adabasic", "cardalog", "cabol", "karda", "pascard")

# Plutus V3 mainnet protocol parameters (matches comparison/v3-bench/protocol-parameters.json)
TX_FEE_PER_BYTE = 44.0
PRICE_MEMORY = 0.0577
PRICE_STEPS = 0.0000721


def _git(*args: str) -> str:
    proc = subprocess.run(
        ["git", "-C", str(ROOT), *args], capture_output=True, text=True, timeout=30
    )
    if proc.returncode != 0:
        raise RuntimeError(f"git {' '.join(args)} failed: {proc.stderr.strip()}")
    return proc.stdout


def git_resolve(rev: str) -> str:
    return _git("rev-parse", f"{rev}^{{commit}}").strip()


def git_show_text(rev: str, rel_path: str) -> str:
    """Blob text at rev; raises (never silently skips) when absent."""
    return _git("show", f"{rev}:{rel_path}")


def git_tree(rev: str) -> list[str]:
    return _git("ls-tree", "-r", "--name-only", rev).splitlines()


def _sha(text: str) -> str:
    return hashlib.sha256(text.encode()).hexdigest()


def normalize_class(raw: str) -> str:
    cls = " ".join(str(raw).strip().upper().replace("-", " ").split())
    if cls in ("FAITHFUL", "PARTIAL", "RECORDED GAP"):
        return cls
    raise ValueError(f"unknown ledger class: {raw!r}")


def parse_ledger(text: str, where: str) -> dict[str, str]:
    """unit/unit_id -> normalized class. Duplicate or malformed rows raise."""
    out: dict[str, str] = {}
    for lineno, line in enumerate(text.splitlines(), 1):
        if not line.strip():
            continue
        row = json.loads(line)
        uid = row.get("unit", row.get("unit_id"))
        if not uid or "class" not in row:
            raise ValueError(f"{where}:{lineno}: row lacks unit/unit_id or class")
        if uid in out:
            raise ValueError(f"{where}:{lineno}: duplicate unit id {uid!r}")
        out[uid] = normalize_class(row["class"])
    if not out:
        raise ValueError(f"{where}: empty ledger")
    return out


def ledger_paths_at(rev: str) -> dict[str, str]:
    """lang -> path, discovered from the tree at rev (ledgers.py scheme)."""
    tree = set(git_tree(rev))
    found: dict[str, str] = {}
    for path in sorted(tree):
        prefix = CORPUS_ROOT + "/"
        if path.startswith(prefix) and path.endswith("-ledger.jsonl"):
            rest = path[len(prefix):]
            if "/" not in rest:
                found[rest.split("-", 1)[0]] = path
    for lang, path in (("cardalog", CARDALOG_LEDGER), ("cabol", CABOL_LEDGER)):
        if path in tree:
            found[lang] = path
    if set(found) != set(CORPUS_LANGS):
        raise RuntimeError(
            f"{rev}: ledger languages {sorted(found)} != expected {sorted(CORPUS_LANGS)}"
        )
    return found


def corpus_at(wave: str, rev_ref: str) -> dict:
    rev = git_resolve(rev_ref)
    paths = ledger_paths_at(rev)
    lanes: dict[str, dict[str, str]] = {}
    sources: dict[str, dict] = {}
    for lang, path in sorted(paths.items()):
        text = git_show_text(rev, path)
        lanes[lang] = parse_ledger(text, f"{rev_ref}:{path}")
        sources[lang] = {"path": path, "sha256": _sha(text), "total": len(lanes[lang])}
    common: set[str] = set.intersection(*(set(v) for v in lanes.values()))
    union_faithful = sum(
        1 for uid in common if any(lanes[l][uid] == "FAITHFUL" for l in lanes)
    )
    langs = {}
    for lang in CORPUS_LANGS:
        vals = lanes[lang].values()
        langs[lang] = [
            sum(1 for v in vals if v == "FAITHFUL"),
            sum(1 for v in vals if v == "PARTIAL"),
            sum(1 for v in vals if v == "RECORDED GAP"),
        ]
    return {
        "wave": wave,
        "rev_ref": rev_ref,
        "rev": rev,
        "common_ids": len(common),
        "union_faithful": union_faithful,
        "langs": langs,
        "sources": sources,
    }


def apply_overlay(cells: list[dict], overlay_cells: list[dict]) -> tuple[list[dict], list, list]:
    """Merge ok overlay cells; returns (cells, replaced_keys, added_keys)."""
    out = list(cells)
    index = {(c.get("workload"), c.get("lang")): i for i, c in enumerate(out)}
    replaced, added = [], []
    for oc in overlay_cells:
        if oc.get("status") != "ok" or not oc.get("workload") or not oc.get("lang"):
            continue
        key = (oc["workload"], oc["lang"])
        if key in index:
            out[index[key]] = oc
            replaced.append(list(key))
        else:
            index[key] = len(out)
            out.append(oc)
            added.append(list(key))
    return out, replaced, added


def summarize_cells(cells: list[dict]) -> dict:
    """Group cells by workload -> lang -> metrics."""
    out: dict[str, dict[str, dict]] = {}
    for c in cells:
        lang = c.get("lang")
        wl = c.get("workload")
        if not lang or not wl:
            continue
        results = c.get("results") or []
        total = len(results)
        matched = sum(1 for r in results if r.get("ok"))
        accepts = [r for r in results if r.get("expected") == "accept" and r.get("ok") and r.get("cpu") is not None]
        first_accept = accepts[0] if accepts else None
        avg_cpu = round(sum(r["cpu"] for r in accepts) / len(accepts)) if accepts else None
        avg_mem = round(sum(r["memory"] for r in accepts) / len(accepts)) if accepts else None
        first_cpu = first_accept["cpu"] if first_accept else None
        first_mem = first_accept["memory"] if first_accept else None
        flat_b = c.get("flat_bytes")
        wit_b = c.get("witness_bytes")
        fee_lovelace = None
        if wit_b is not None and first_cpu is not None and first_mem is not None:
            fee_lovelace = round(
                wit_b * TX_FEE_PER_BYTE + first_mem * PRICE_MEMORY + first_cpu * PRICE_STEPS
            )
        out.setdefault(wl, {})[lang] = {
            "status": c.get("status", "unknown"),
            "note": (c.get("note") or "")[:160],
            "matched": matched,
            "total": total,
            "flat_bytes": flat_b,
            "witness_bytes": wit_b,
            "first_scenario": first_accept["name"] if first_accept else None,
            "first_cpu": first_cpu,
            "first_mem": first_mem,
            "avg_cpu": avg_cpu,
            "avg_mem": avg_mem,
            "fee_lovelace": fee_lovelace,
        }
    return out


def collect_data(overlay_path: Path | None = None) -> dict:
    overlay_info = None
    overlay_cells: list[dict] = []
    if overlay_path is not None:
        if not overlay_path.is_file():
            raise FileNotFoundError(f"--overlay not found: {overlay_path}")
        text = overlay_path.read_text(encoding="utf-8")
        overlay_cells = list(json.loads(text).get("cells") or [])
        overlay_info = {
            "path": str(overlay_path.resolve()),
            "sha256": _sha(text),
            "cells_considered": len(overlay_cells),
        }
        print(
            f"OVERLAY (explicit --overlay, not part of any git revision): {overlay_info['path']}",
            file=sys.stderr,
        )

    snapshots = []
    for label, short, rev_ref in BENCH_SNAPSHOTS:
        rev = git_resolve(rev_ref)
        text = git_show_text(rev, BENCH_RESULTS)
        cells = list(json.loads(text).get("cells") or [])
        # Drop Damp from Plutus V3 view (re-homed to Midnight)
        cells = [c for c in cells if c.get("lang") != "damp"]
        snapshots.append({
            "label": label,
            "short": short,
            "rev_ref": rev_ref,
            "rev": rev,
            "source": BENCH_RESULTS,
            "source_sha256": _sha(text),
            "overlay": None,
            "workloads": summarize_cells(cells),
        })

    for level in (1, 3):
        for label, ref, phase in WAVE_RUNS:
            rev = git_resolve(ref)
            path = f"comparison/v3-bench/results/wave4e/{phase}-o{level}.json"
            text = git_show_text(rev, path)
            external_text = git_show_text(rev, EXTERNAL)
            external = json.loads(external_text)
            references = external["cells"]
            result = json.loads(text)
            if (len(references) != 28 or
                    external["env"]["pluc_sha256"] != result["env"]["pluc_sha256"]):
                raise ValueError(f"incomplete or incompatible ecosystem at {rev}")
            family = result["cells"]
            keys = {(c["workload"], c["lang"]) for c in family}
            expected = {(w, l) for w in ("auction", "vesting", "escrow", "minting") for l in FAMILY}
            if (keys != expected or len(family) != len(keys)
                    or result["env"]["opt_level"] != level):
                raise ValueError(f"incorrect family coverage or level in {path}")
            combined = references + family
            snap_overlay = None
            if overlay_info is not None and level == 3 and (label, ref, phase) == WAVE_RUNS[-1]:
                combined, replaced, added = apply_overlay(combined, overlay_cells)
                snap_overlay = {**overlay_info, "replaced": replaced, "added": added}
                print(f"OVERLAY applied to {label} O3: replaced={replaced} added={added}", file=sys.stderr)
            snapshots.append({
                "label": f"{label} O{level} · canonical TxOut vectors",
                "level": level, "short": label, "rev_ref": ref, "rev": rev,
                "refreshed": bool(external["env"].get("refresh")),
                "external": EXTERNAL, "external_sha256": _sha(external_text),
                "source": path, "source_sha256": _sha(text), "overlay": snap_overlay,
                "workloads": summarize_cells([c for c in combined if c["lang"] != "damp"]),
            })

    # Step 3 dual track: when the saved O3 --unchecked results are present in
    # the working tree, append current-tree snapshots for checked O3/O1 and
    # O3 --unchecked (family cells from those files, externals from the saved
    # external.json). Provenance records file sha256s and the HEAD rev.
    wave4e_dir = ROOT / "comparison/v3-bench/results/wave4e"
    unchecked_path = wave4e_dir / "after-o3-unchecked.json"
    if unchecked_path.is_file():
        rev = git_resolve("HEAD")
        external_text = (ROOT / EXTERNAL).read_text(encoding="utf-8")
        external = json.loads(external_text)
        references = external["cells"]
        for fname, level, mode, short in (
            ("after-o3.json", 3, "checked", "Step 3 checked"),
            ("after-o1.json", 1, "checked", "Step 3 checked"),
            ("after-o3-unchecked.json", 3, "unchecked", "Step 3 --unchecked"),
        ):
            text = (wave4e_dir / fname).read_text(encoding="utf-8")
            result = json.loads(text)
            if (len(references) != 28 or
                    external["env"]["pluc_sha256"] != result["env"]["pluc_sha256"]):
                raise ValueError(f"incompatible ecosystem in {fname}")
            family = result["cells"]
            keys = {(c["workload"], c["lang"]) for c in family}
            expected = {(w, l) for w in ("auction", "vesting", "escrow", "minting") for l in FAMILY}
            env_mode = result["env"].get("check_mode", "checked")
            if (keys != expected or len(family) != len(keys)
                    or result["env"].get("opt_level") != level or env_mode != mode):
                raise ValueError(f"incorrect family coverage, level or check mode in {fname}")
            path = f"comparison/v3-bench/results/wave4e/{fname}"
            mode_label = "O3 --unchecked" if mode == "unchecked" else f"O{level} checked"
            snapshots.append({
                "label": f"v0.3.0 Step 3 · {mode_label} (current tree)",
                "level": level, "check_mode": mode, "current": True,
                "short": short, "rev_ref": rev[:9], "rev": rev,
                "refreshed": bool(external["env"].get("refresh")),
                "external": EXTERNAL, "external_sha256": _sha(external_text),
                "source": path, "source_sha256": _sha(text), "overlay": None,
                "workloads": summarize_cells([c for c in references + family if c["lang"] != "damp"]),
            })

    return {
        "generated_at": datetime.now(timezone.utc).strftime("%Y-%m-%d %H:%M UTC"),
        "snapshots": snapshots,
        "corpus": [corpus_at(wave, ref) for wave, ref in CORPUS_MILESTONES],
    }


HTML_TEMPLATE = r"""<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1.0">
<title>CABOL Plutus V3 Benchmark &amp; Corpus Dashboard</title>
<style>
  :root {
    --bg: #0d1117;
    --surface: #161b22;
    --surface-2: #1f2631;
    --border: #30363d;
    --text: #e6edf3;
    --muted: #8b949e;
    --accent: #58a6ff;
    --green: #3fb950;
    --amber: #d29922;
    --red: #f85149;
    --purple: #bc8cff;
    --cyan: #39c5cf;
    --mono: ui-monospace, SFMono-Regular, Menlo, Monaco, Consolas, monospace;
    --sans: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, Helvetica, Arial, sans-serif;
  }
  * { box-sizing: border-box; }
  body {
    margin: 0; background: var(--bg); color: var(--text);
    font-family: var(--sans); line-height: 1.55;
  }
  .wrap { max-width: 1280px; margin: 0 auto; padding: 28px 24px 72px; }
  header {
    display: flex; justify-content: space-between; align-items: flex-end;
    flex-wrap: wrap; gap: 16px; padding-bottom: 20px; border-bottom: 1px solid var(--border);
  }
  h1 { margin: 0 0 6px; font-size: clamp(1.6rem, 3vw, 2.35rem); letter-spacing: -0.02em; }
  .sub { color: var(--muted); font-size: 0.95rem; margin: 0; }
  .pill {
    font-family: var(--mono); font-size: 0.78rem; color: var(--accent);
    background: rgba(88,166,255,0.12); border: 1px solid rgba(88,166,255,0.3);
    padding: 5px 11px; border-radius: 999px;
  }

  .kpis {
    display: grid; grid-template-columns: repeat(auto-fit, minmax(220px, 1fr));
    gap: 14px; margin: 24px 0 32px;
  }
  .kpi {
    background: var(--surface); border: 1px solid var(--border);
    border-radius: 12px; padding: 16px 18px;
  }
  .kpi-lbl { font-size: 0.76rem; text-transform: uppercase; letter-spacing: 0.06em; color: var(--muted); }
  .kpi-val { font-size: 1.75rem; font-weight: 700; margin: 4px 0; font-variant-numeric: tabular-nums; }
  .kpi-sub { font-size: 0.82rem; color: var(--muted); }

  .card {
    background: var(--surface); border: 1px solid var(--border);
    border-radius: 12px; padding: 20px 22px; margin-bottom: 22px;
  }
  .card-head {
    display: flex; justify-content: space-between; align-items: center;
    flex-wrap: wrap; gap: 12px; margin-bottom: 16px;
  }
  .card-head h2 { margin: 0; font-size: 1.25rem; }
  .controls { display: flex; gap: 8px; flex-wrap: wrap; }
  .btn {
    background: var(--surface-2); color: var(--muted); border: 1px solid var(--border);
    padding: 6px 12px; border-radius: 8px; cursor: pointer; font-size: 0.83rem; font-weight: 600;
    transition: all 0.15s;
  }
  .btn:hover { color: var(--text); border-color: var(--accent); }
  .btn.active { background: rgba(88,166,255,0.16); color: var(--text); border-color: var(--accent); }

  .grid-2 { display: grid; grid-template-columns: 1.25fr 1fr; gap: 18px; }
  @media (max-width: 980px) { .grid-2 { grid-template-columns: 1fr; } }

  .chart-box {
    background: #0b0f15; border: 1px solid var(--border); border-radius: 10px;
    padding: 14px; overflow-x: auto;
  }
  .legend { display: flex; flex-wrap: wrap; gap: 12px; margin-top: 10px; font-size: 0.8rem; color: var(--muted); }
  .legend-item { display: inline-flex; align-items: center; gap: 6px; }
  .dot { width: 10px; height: 10px; border-radius: 50%; display: inline-block; }

  .bar-list { display: flex; flex-direction: column; gap: 10px; }
  .bar-item { display: grid; grid-template-columns: 118px 1fr 92px; align-items: center; gap: 10px; font-size: 0.86rem; }
  .bar-name { font-weight: 600; white-space: nowrap; overflow: hidden; text-overflow: ellipsis; }
  .bar-track { height: 18px; background: #0b0f15; border: 1px solid var(--border); border-radius: 6px; overflow: hidden; position: relative; }
  .bar-fill { height: 100%; border-radius: 5px; transition: width 0.25s ease; }
  .bar-val { font-family: var(--mono); text-align: right; font-size: 0.82rem; font-variant-numeric: tabular-nums; }
  .tag-ours { color: var(--accent); }

  .table-wrap { overflow-x: auto; border: 1px solid var(--border); border-radius: 10px; }
  table { width: 100%; border-collapse: collapse; font-size: 0.86rem; }
  th, td { padding: 10px 12px; text-align: left; border-bottom: 1px solid var(--border); }
  th { background: var(--surface-2); font-size: 0.76rem; text-transform: uppercase; letter-spacing: 0.05em; color: var(--muted); }
  tr:last-child td { border-bottom: none; }
  td.num, th.num { text-align: right; font-family: var(--mono); font-variant-numeric: tabular-nums; }
  .badge-ok { background: rgba(63,185,80,0.15); color: var(--green); padding: 2px 7px; border-radius: 999px; font-family: var(--mono); font-size: 0.74rem; }
  .badge-na { background: rgba(139,148,158,0.16); color: var(--muted); padding: 2px 7px; border-radius: 999px; font-family: var(--mono); font-size: 0.74rem; }
  .delta-good { color: var(--green); }
  .delta-bad { color: #ff8484; }
  .delta-good, .delta-bad { font-family: var(--mono); font-size: 0.8rem; }

  footer {
    margin-top: 32px; padding-top: 16px; border-top: 1px solid var(--border);
    color: var(--muted); font-size: 0.82rem; display: flex; justify-content: space-between; flex-wrap: wrap; gap: 10px;
  }
</style>
</head>
<body>
<div class="wrap">
  <header>
    <div>
      <h1>CABOL Plutus V3 Benchmark &amp; Corpus Dashboard</h1>
      <p class="sub">Saved pinned-<code>pluc</code> benchmark results at each named revision · recorded corpus ledger labels (not re-measured here) · 4 workloads</p>
    </div>
    <div class="pill" id="gen-stamp"></div>
  </header>

  <div class="kpis" id="kpi-row"></div>

  <!-- SECTION 1: OVER TIME + LEADERBOARD -->
  <div class="card">
    <div class="card-head">
      <h2>1. On-Chain Benchmark Over Time &amp; Ecosystem Leaderboard</h2>
      <div class="controls">
        <div class="controls" id="level-controls"></div>
        <div class="controls" id="check-controls"></div>
        <div class="controls" id="wl-controls"></div>
        <div class="controls" id="metric-controls"></div>
      </div>
    </div>

    <p class="sub">The optimization level and check mode apply to the five CABOL family compilers (checked by default; <code>--unchecked</code> is the O3 dual track). The seven reference compilers were remeasured once on the same canonical TxOut vectors. Earlier snapshots use the original encodings.</p>
    <div class="grid-2">
      <div>
        <div class="chart-box" id="bench-line-chart"></div>
        <div class="legend" id="bench-legend"></div>
      </div>
      <div>
        <div style="font-size:0.86rem;color:var(--muted);margin-bottom:10px;font-weight:600;" id="lb-title">Latest Ecosystem Snapshot</div>
        <div class="bar-list" id="leaderboard"></div>
      </div>
    </div>
  </div>

  <!-- SECTION 2: FULL TABLE -->
  <div class="card">
    <div class="card-head">
      <h2>2. Detailed Latest Metrics (All Compilers · Selected Workload)</h2>
      <span style="font-size:0.82rem;color:var(--muted);">Changes since the unified IR baseline</span>
    </div>
    <div class="table-wrap">
      <table>
        <thead>
          <tr>
            <th>Compiler</th>
            <th>Family</th>
            <th class="num">Verdicts</th>
            <th class="num">Flat Bytes</th>
            <th class="num">Unified IR → v0.3 optimizer</th>
            <th class="num">1st Accept CPU</th>
            <th class="num">1st Accept Mem</th>
            <th class="num">Est. Fee (lovelace)</th>
          </tr>
        </thead>
        <tbody id="detail-tbody"></tbody>
      </table>
    </div>
  </div>

  <!-- SECTION 4: TOP-30 NEXT-GEN -->
  __TOP30_SECTION__

  <!-- SECTION 3: CORPUS OVER TIME -->
  <div class="card">
    <div class="card-head">
      <h2>3. FAITHFUL ledger labels by language</h2>
      <span style="font-size:0.82rem;color:var(--muted);">Counts use each language’s full ledger. The union covers IDs shared by all five languages. · labels, not fresh compiler measurements</span>
    </div>
    <div class="chart-box" id="corpus-chart"></div>
    <div class="legend" id="corpus-legend"></div>
  </div>

  <div class="card" style="padding:14px 22px;">
    <div style="font-size:0.82rem;color:var(--muted);" id="provenance"></div>
  </div>

  <footer>
    <div>Generated by <code>scripts/gen_benchmark_dashboard.py</code> from git revisions only (no working-tree overlay unless explicitly passed with <code>--overlay</code> and listed above)</div>
    <div>Midnight ZKIR comparison (Compact/Minokawa, Minocrab, Damp) tracked separately under <code>comparison/midnight-bench/</code></div>
  </footer>
</div>

<script>
const DATA = __DASHBOARD_JSON__;

const COMPILER_META = {
  pebble:   { name: "Pebble 0.7.1",    group: "Ecosystem (TS)",      color: "#39c5cf", ours: false },
  moist:    { name: "Moist (Lean 4)",  group: "Ecosystem (Lean 4)",  color: "#f778ba", ours: false },
  scalus:   { name: "Scalus (Scala 3)",group: "Ecosystem (Scala 3)", color: "#ffa657", ours: false },
  aiken:    { name: "Aiken 1.1.24",    group: "Ecosystem (Aiken)",   color: "#d29922", ours: false },
  opshin:   { name: "OpShin (Python)", group: "Ecosystem (Python)",  color: "#a371f7", ours: false },
  plinth:   { name: "Plinth (Haskell)",group: "Ecosystem (Haskell)", color: "#8b949e", ours: false },
  plutarch: { name: "Plutarch (eDSL)", group: "Ecosystem (Haskell)", color: "#6e7681", ours: false },
  cardalog: { name: "CardaLog",        group: "CABOL Family (Prolog)", color: "#3fb950", ours: true },
  adabasic: { name: "AdaBasic",        group: "CABOL Family (BASIC)",  color: "#58a6ff", ours: true },
  pascard:  { name: "PasCard",         group: "CABOL Family (Pascal)", color: "#79c0ff", ours: true },
  karda:    { name: "Karda",           group: "CABOL Family (K3/K4)",  color: "#56d364", ours: true },
  cabol:    { name: "CABOL",           group: "CABOL Family (COBOL)",  color: "#bc8cff", ours: true },
};

const WORKLOADS = [
  { id: "auction", label: "Auction" },
  { id: "vesting", label: "Vesting" },
  { id: "escrow",  label: "Escrow" },
  { id: "minting", label: "Minting" },
];

const METRICS = [
  { id: "flat_bytes",   label: "Flat Bytes", fmt: v => v.toLocaleString() + " B" },
  { id: "first_cpu",    label: "CPU Units",  fmt: v => (v / 1e6).toFixed(2) + "M" },
  { id: "first_mem",    label: "Mem Units",  fmt: v => (v / 1e3).toFixed(1) + "K" },
  { id: "fee_lovelace", label: "Fee Score",  fmt: v => v.toLocaleString() + " lov" },
];

let activeLevel = 3;
let activeCheckMode = "checked";
function selectedSnapshots() {
  return DATA.snapshots.filter(s =>
    (s.level === activeLevel || (!s.level && activeLevel === 3)) &&
    ((s.check_mode || "checked") === activeCheckMode));
}
function setLevel(level) { activeLevel = level; renderAll(); }
function setCheckMode(mode) {
  activeCheckMode = mode;
  if (mode === "unchecked") activeLevel = 3;
  renderAll();
}

let activeWorkload = "auction";
let activeMetric = "flat_bytes";

document.getElementById("gen-stamp").textContent = "Updated " + DATA.generated_at;

function renderKPIs() {
  const latest = selectedSnapshots().at(-1);
  const base = selectedSnapshots().find(s => s.short === "Unified IR");
  const aucNow = latest.workloads.auction || {};
  const aucBase = base.workloads.auction || {};
  const compilers = Object.keys(COMPILER_META);
  const cells = compilers.flatMap(lang => WORKLOADS.map(w => latest.workloads[w.id]?.[lang]));
  const passed = c => c?.status === "ok" && c.total > 0 && c.matched === c.total;
  const builtCount = compilers.filter(lang => WORKLOADS.every(w => passed(latest.workloads[w.id]?.[lang]))).length;
  const vectors = cells.reduce((n,c) => n + (c?.total || 0), 0);
  const matches = cells.reduce((n,c) => n + (c?.matched || 0), 0);
  const bestOurFlat = Math.min(...["cabol","cardalog","adabasic","pascard","karda"].map(k => aucNow[k]?.flat_bytes || 1e9));
  const baseOurFlat = Math.min(...["cabol","cardalog","adabasic","pascard","karda"].map(k => aucBase[k]?.flat_bytes || 1e9));
  const bestOurCpu = Math.min(...["cabol","cardalog","adabasic","pascard","karda"].map(k => aucNow[k]?.first_cpu || 1e15));
  const aikenCpu = aucNow.aiken?.first_cpu || 1;
  const latestCorpus = DATA.corpus[DATA.corpus.length - 1];
  const firstCorpus = DATA.corpus[0];

  const kpis = [
    {
      lbl: "Best Cardano IR auction size",
      val: bestOurFlat.toLocaleString() + " B",
      sub: `Unified IR baseline ${baseOurFlat.toLocaleString()} B at -O${activeLevel}`,
      cls: "color:var(--green)"
    },
    {
      lbl: "Best Cardano IR auction CPU",
      val: (bestOurCpu / 1e6).toFixed(2) + "M",
      sub: `Recorded Aiken CPU ${(aikenCpu/1e6).toFixed(1)}M`,
      cls: "color:var(--accent)"
    },
    {
      lbl: "Compilers passing all workloads",
      val: `${builtCount} / ${compilers.length}`,
      sub: `${matches} / ${vectors} saved verdicts match`,
      cls: "color:var(--cyan)"
    },
    {
      lbl: "Corpus FAITHFUL Union (common IDs)",
      val: `${latestCorpus.union_faithful} / ${latestCorpus.common_ids}`,
      sub: `${(latestCorpus.union_faithful/latestCorpus.common_ids*100).toFixed(1)}% — ledger labels at ${latestCorpus.rev.slice(0,9)}, up from ${firstCorpus.union_faithful} / ${firstCorpus.common_ids} at ${firstCorpus.wave}`,
      cls: "color:var(--purple)"
    },
  ];
  document.getElementById("kpi-row").innerHTML = kpis.map(k => `
    <div class="kpi">
      <div class="kpi-lbl">${k.lbl}</div>
      <div class="kpi-val" style="${k.cls}">${k.val}</div>
      <div class="kpi-sub">${k.sub}</div>
    </div>
  `).join("");
}

function renderControls() {
  document.getElementById("level-controls").innerHTML = [3,1].map(n =>
    `<button class="btn ${n === activeLevel ? "active" : ""}" onclick="setLevel(${n})">-O${n}</button>`
  ).join("");
  document.getElementById("check-controls").innerHTML = [["checked", "checked"], ["unchecked", "--unchecked"]].map(([m, lbl]) =>
    `<button class="btn ${m === activeCheckMode ? "active" : ""}" onclick="setCheckMode('${m}')">${lbl}</button>`
  ).join("");
  document.getElementById("wl-controls").innerHTML = WORKLOADS.map(w => `
    <button class="btn ${w.id === activeWorkload ? "active" : ""}" onclick="setWorkload('${w.id}')">${w.label}</button>
  `).join("");
  document.getElementById("metric-controls").innerHTML = METRICS.map(m => `
    <button class="btn ${m.id === activeMetric ? "active" : ""}" onclick="setMetric('${m.id}')">${m.label}</button>
  `).join("");
}

function setWorkload(id) { activeWorkload = id; renderAll(); }
function setMetric(id) { activeMetric = id; renderAll(); }

function renderBenchLineChart() {
  const snaps = selectedSnapshots();
  const metricObj = METRICS.find(m => m.id === activeMetric);
  const trackLangs = ["aiken", "cabol", "cardalog", "adabasic", "pascard", "karda", "pebble", "moist", "scalus", "opshin"];

  const values = [];
  snaps.forEach(s => {
    const wl = s.workloads[activeWorkload] || {};
    trackLangs.forEach(l => {
      const v = wl[l]?.[activeMetric];
      if (typeof v === "number") values.push(v);
    });
  });
  const maxV = Math.max(...values, 1) * 1.12;
  const W = 620, H = 290, padL = 62, padR = 26, padT = 22, padB = 40;
  const plotW = W - padL - padR, plotH = H - padT - padB;
  const xAt = i => snaps.length === 1 ? padL + plotW/2 : padL + (i / (snaps.length - 1)) * plotW;
  const yAt = v => padT + plotH - (v / maxV) * plotH;

  let svg = `<svg viewBox="0 0 ${W} ${H}" width="100%" style="display:block;font-family:var(--mono);">`;
  // Grid
  for (let g = 0; g <= 4; g++) {
    const v = (maxV / 4) * g;
    const y = yAt(v);
    svg += `<line x1="${padL}" y1="${y}" x2="${W-padR}" y2="${y}" stroke="#21262d" stroke-width="1"/>`;
    svg += `<text x="${padL-8}" y="${y+4}" fill="#8b949e" font-size="10" text-anchor="end">${metricObj.fmt(Math.round(v))}</text>`;
  }
  snaps.forEach((s, i) => {
    const x = xAt(i);
    svg += `<line x1="${x}" y1="${padT}" x2="${x}" y2="${H-padB}" stroke="#21262d" stroke-dasharray="3 3"/>`;
    svg += `<text x="${x}" y="${H-14}" fill="#c9d1d9" font-size="11" text-anchor="middle">${s.short}</text>`;
  });

  // Lines & Points
  trackLangs.forEach(l => {
    const meta = COMPILER_META[l];
    const pts = [];
    snaps.forEach((s, i) => {
      const v = s.workloads[activeWorkload]?.[l]?.[activeMetric];
      if (typeof v === "number") {
        const old = {pebble: "Pebble 0.6.3", aiken: "Aiken 1.1.17"};
        pts.push([xAt(i), yAt(v), v, s.refreshed ? meta.name : (old[l] || meta.name)]);
      }
    });
    if (pts.length > 1) {
      const d = pts.map((p, idx) => `${idx ? "L" : "M"}${p[0].toFixed(1)},${p[1].toFixed(1)}`).join(" ");
      svg += `<path d="${d}" fill="none" stroke="${meta.color}" stroke-width="${meta.ours ? 2.6 : 1.9}" stroke-dasharray="${meta.ours ? "" : "5 3"}" opacity="0.92"/>`;
    }
    pts.forEach(p => {
      svg += `<circle cx="${p[0].toFixed(1)}" cy="${p[1].toFixed(1)}" r="${meta.ours ? 4.5 : 4}" fill="${meta.color}" stroke="#0d1117" stroke-width="1.5"><title>${p[3]}: ${metricObj.fmt(p[2])}</title></circle>`;
    });
  });

  svg += `</svg>`;
  document.getElementById("bench-line-chart").innerHTML = svg;
  document.getElementById("bench-legend").innerHTML = trackLangs.map(l => {
    const m = COMPILER_META[l];
    return `<span class="legend-item"><span class="dot" style="background:${m.color}"></span>${m.name}</span>`;
  }).join("");
}

function renderLeaderboardAndTable() {
  const latest = selectedSnapshots().at(-1);
  const base = selectedSnapshots().find(s => s.short === "Unified IR");
  const wlNow = latest.workloads[activeWorkload] || {};
  const wlBase = base.workloads[activeWorkload] || {};
  const metricObj = METRICS.find(m => m.id === activeMetric);
  const wlObj = WORKLOADS.find(w => w.id === activeWorkload);

  document.getElementById("lb-title").textContent = `${wlObj.label} — ${metricObj.label} (Lower is Better) · ${activeCheckMode === "unchecked" ? "O3 --unchecked" : "checked -O" + activeLevel}`;

  const allLangs = Object.keys(COMPILER_META);
  const okRows = allLangs
    .map(l => ({ lang: l, cell: wlNow[l], meta: COMPILER_META[l] }))
    .filter(r => r.cell && r.cell.status === "ok" && typeof r.cell[activeMetric] === "number")
    .sort((a, b) => a.cell[activeMetric] - b.cell[activeMetric]);

  const maxV = Math.max(...okRows.map(r => r.cell[activeMetric]), 1);
  document.getElementById("leaderboard").innerHTML = okRows.map(r => {
    const pct = Math.max(4, (r.cell[activeMetric] / maxV) * 100);
    return `
      <div class="bar-item">
        <div class="bar-name ${r.meta.ours ? "tag-ours" : ""}">${r.meta.name}</div>
        <div class="bar-track"><div class="bar-fill" style="width:${pct.toFixed(1)}%;background:${r.meta.color};"></div></div>
        <div class="bar-val">${metricObj.fmt(r.cell[activeMetric])}</div>
      </div>
    `;
  }).join("");

  // Table (built sorted by flat_bytes, then unbuilt)
  const sortedAll = allLangs
    .map(l => ({ lang: l, cell: wlNow[l], base: wlBase[l], meta: COMPILER_META[l] }))
    .sort((a, b) => {
      const aOk = a.cell?.status === "ok" ? 0 : 1;
      const bOk = b.cell?.status === "ok" ? 0 : 1;
      if (aOk !== bOk) return aOk - bOk;
      return (a.cell?.flat_bytes ?? 1e9) - (b.cell?.flat_bytes ?? 1e9);
    });

  document.getElementById("detail-tbody").innerHTML = sortedAll.map(r => {
    const c = r.cell;
    const ok = c && c.status === "ok" && c.total > 0 && c.matched === c.total;
    let deltaHtml = "—";
    if (ok && r.meta.ours && r.base?.flat_bytes && c.flat_bytes) {
      const diff = c.flat_bytes - r.base.flat_bytes;
      if (diff !== 0) {
        const pct = Math.round((diff / r.base.flat_bytes) * 100);
        deltaHtml = `<span class="${diff > 0 ? 'delta-bad' : 'delta-good'}">${diff > 0 ? "+" : ""}${diff.toLocaleString()} B (${pct}%)</span>`;
      } else {
        deltaHtml = `<span style="color:var(--muted);">0 B</span>`;
      }
    }
    return `
      <tr>
        <td><strong style="color:${r.meta.ours ? "var(--text)" : "var(--muted)"}">${r.meta.name}</strong></td>
        <td style="color:var(--muted);">${r.meta.group}</td>
        <td class="num">${ok ? `<span class="badge-ok">${c.matched}/${c.total}</span>` : `<span class="badge-na">${c?.status === "ok" ? "incomplete" : "unavailable"}</span>`}</td>
        <td class="num">${ok && c.flat_bytes != null ? c.flat_bytes.toLocaleString() + " B" : "—"}</td>
        <td class="num">${deltaHtml}</td>
        <td class="num">${ok && c.first_cpu != null ? (c.first_cpu/1e6).toFixed(2) + "M" : "—"}</td>
        <td class="num">${ok && c.first_mem != null ? (c.first_mem/1e3).toFixed(1) + "K" : "—"}</td>
        <td class="num">${ok && c.fee_lovelace != null ? c.fee_lovelace.toLocaleString() : "—"}</td>
      </tr>
    `;
  }).join("");
}

function renderCorpusChart() {
  const pts = DATA.corpus;
  const series = [
    { id: "union",    name: "Union (≥1 Lang)", color: "#ffffff", get: p => p.union_faithful, bold: true },
    { id: "pascard",  name: "PasCard",         color: "#79c0ff", get: p => p.langs.pascard[0] },
    { id: "cardalog", name: "CardaLog",        color: "#3fb950", get: p => p.langs.cardalog[0] },
    { id: "adabasic", name: "AdaBasic",        color: "#58a6ff", get: p => p.langs.adabasic[0] },
    { id: "karda",    name: "Karda",           color: "#56d364", get: p => p.langs.karda[0] },
    { id: "cabol",    name: "CABOL (COBOL)",   color: "#bc8cff", get: p => p.langs.cabol[0] },
  ];
  const ymax = Math.max(...pts.map(p => p.common_ids || p.union_faithful), 1);
  const W = 1140, H = 280, padL = 52, padR = 45, padT = 22, padB = 38;
  const plotW = W - padL - padR, plotH = H - padT - padB;
  const xAt = i => padL + (i / (pts.length - 1)) * plotW;
  const yAt = v => padT + plotH - (v / ymax) * plotH;

  let svg = `<svg viewBox="0 0 ${W} ${H}" width="100%" style="display:block;font-family:var(--mono);">`;
  [0, 1, 2, 3, 4, 5].map(g => Math.round(ymax * g / 5)).forEach(v => {
    const y = yAt(v);
    svg += `<line x1="${padL}" y1="${y}" x2="${W-padR}" y2="${y}" stroke="${v === ymax ? "#3fb950" : "#21262d"}" stroke-dasharray="${v === ymax ? "4 4" : ""}"/>`;
    svg += `<text x="${padL-8}" y="${y+4}" fill="${v === ymax ? "#3fb950" : "#8b949e"}" font-size="10" text-anchor="end">${v}</text>`;
  });
  pts.forEach((p, i) => {
    const x = xAt(i);
    svg += `<line x1="${x}" y1="${padT}" x2="${x}" y2="${H-padB}" stroke="#21262d" stroke-dasharray="3 3"/>`;
    svg += `<text x="${x}" y="${H-14}" fill="#c9d1d9" font-size="11" text-anchor="middle">${p.wave}</text>`;
  });

  series.forEach(s => {
    const d = pts.map((p, i) => `${i ? "L" : "M"}${xAt(i).toFixed(1)},${yAt(s.get(p)).toFixed(1)}`).join(" ");
    svg += `<path d="${d}" fill="none" stroke="${s.color}" stroke-width="${s.bold ? 3 : 2}" opacity="${s.bold ? 1 : 0.88}"/>`;
    pts.forEach((p, i) => {
      const v = s.get(p);
      svg += `<circle cx="${xAt(i).toFixed(1)}" cy="${yAt(v).toFixed(1)}" r="${s.bold ? 4.5 : 3.5}" fill="${s.color}" stroke="#0d1117" stroke-width="1.4"><title>${s.name} @ ${p.wave} (${p.rev.slice(0,9)}): ${v} / ${p.common_ids} common IDs labelled FAITHFUL</title></circle>`;
    });
  });

  svg += `</svg>`;
  document.getElementById("corpus-chart").innerHTML = svg;
  document.getElementById("corpus-legend").innerHTML = series.map(s => `
    <span class="legend-item"><span class="dot" style="background:${s.color}"></span>${s.name}</span>
  `).join("");
}

function renderProvenance() {
  const bench = DATA.snapshots.map(s =>
    `${s.label}: ${s.source}@${s.rev.slice(0,9)} sha256:${s.source_sha256.slice(0,12)}` +
    (s.external ? ` + ${s.external} sha256:${s.external_sha256.slice(0,12)}` : "") +
    (s.overlay ? ` + OVERLAY ${s.overlay.path} replaced=${JSON.stringify(s.overlay.replaced)} added=${JSON.stringify(s.overlay.added)}` : "")
  ).join(" · ");
  const corpus = DATA.corpus.map(p => `${p.wave}: ${p.rev.slice(0,9)} common=${p.common_ids}`).join(" · ");
  document.getElementById("provenance").textContent =
    "Saved benchmark results · " + bench +
    "  |  Ledger revisions · " + corpus;
}

function renderAll() {
  renderKPIs();
  renderControls();
  renderBenchLineChart();
  renderLeaderboardAndTable();
  renderCorpusChart();
  renderProvenance();
}
renderAll();
</script>
</body>
</html>
"""


def self_test() -> None:
    # Synthetic guards: duplicate ids and unknown classes must raise.
    for bad, why in (
        ('{"unit": "U1", "class": "FAITHFUL"}\n{"unit_id": "U1", "class": "PARTIAL"}\n', "duplicate"),
        ('{"unit": "U1", "class": "MAYBE"}\n', "unknown class"),
    ):
        try:
            parse_ledger(bad, "self-test")
        except ValueError:
            pass
        else:
            raise AssertionError(f"parse_ledger accepted {why}")
    # Overlay merge is explicit and selective.
    cells, replaced, added = apply_overlay(
        [{"workload": "auction", "lang": "aiken", "status": "ok", "v": 1}],
        [
            {"workload": "auction", "lang": "aiken", "status": "ok", "v": 2},
            {"workload": "auction", "lang": "opshin", "status": "ok", "v": 3},
            {"workload": "vesting", "lang": "x", "status": "unbuilt", "v": 4},
        ],
    )
    assert replaced == [["auction", "aiken"]] and added == [["auction", "opshin"]], (replaced, added)
    assert cells[0]["v"] == 2 and len(cells) == 2
    # Full derivation from git: no hardcoded home path, counts reconcile.
    src = Path(__file__).read_text(encoding="utf-8")
    assert ("/" + "Users/") not in src and ("CORPUS_" + "HISTORY") not in src
    data = collect_data()
    assert data["snapshots"] and data["corpus"]
    for snap in data["snapshots"]:
        assert len(snap["rev"]) == 40 and snap["source_sha256"], snap
        assert snap["overlay"] is None, "default run must not apply an overlay"
    for point in data["corpus"]:
        assert 0 <= point["union_faithful"] <= point["common_ids"]
        for lang, triple in point["langs"].items():
            assert sum(triple) == point["sources"][lang]["total"], (point["wave"], lang)
    for snap in data["snapshots"]:
        if snap.get("current"):
            assert snap["check_mode"] in ("checked", "unchecked"), snap
            assert len(snap["workloads"]) == 4
            for rows in snap["workloads"].values():
                assert len(rows) == 12
                assert all(r["matched"] == r["total"] for r in rows.values())
            langs = set().union(*(rows.keys() for rows in snap["workloads"].values()))
            assert len(langs) == 12
            for lang in langs:
                assert sum(snap["workloads"][w][lang]["total"]
                           for w in snap["workloads"]) == 62
    for level in (1, 3):
        runs = [s for s in data["snapshots"]
                if s.get("level") == level and not s.get("current")]
        assert [(s["short"], s["rev_ref"]) for s in runs] == [
            (label, ref) for label, ref, _ in WAVE_RUNS
        ], level
        for snap in runs:
            raw = git_show_text(snap["rev"], EXTERNAL)
            reference = summarize_cells(json.loads(raw)["cells"])
            assert snap["external_sha256"] == _sha(raw)
            assert len(snap["workloads"]) == 4
            languages = FAMILY | set(reference["auction"])
            assert len(languages) == 12
            for lang in languages:
                rows = [workload[lang] for workload in snap["workloads"].values()]
                assert all(r["matched"] == r["total"] for r in rows)
                assert sum(r["total"] for r in rows) == 62
            for workload, rows in snap["workloads"].items():
                assert len(rows) == 12
                original = reference[workload]
                assert {k: v for k, v in rows.items() if k not in FAMILY} == {
                    k: v for k, v in original.items() if k not in FAMILY
                }
    latest = data["corpus"][-1]
    assert latest["rev"].startswith("f2ac9976e"), latest["rev"]
    print(
        "self-test ok: latest corpus",
        {k: latest["langs"][k] for k in latest["langs"]},
        "common=", latest["common_ids"],
        "union_faithful=", latest["union_faithful"],
    )


def top30_section() -> str:
    """Static Batches 1-3 summary. Absent results leave the section out."""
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
    head = "".join(f"<th class=\"num\">{labels[k]}</th>" for k in langs)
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
        rows.append(f"<tr><td>{slug}</td>{''.join(tds)}</tr>")
    mark = "100% business-vector parity" if parity else "parity incomplete"
    return f"""
  <div class="card">
    <div class="card-head">
      <h2>4. Top-30 Next-Gen Shootout ({len(slugs)}/30)</h2>
      <span style="font-size:0.82rem;color:var(--muted);">{len(cells)} cells · {mark} · max Flat {max_flat:,} B</span>
    </div>
    <p class="sub">Current tree <code>comparison/v3-bench-top30/results.json</code>. Each language cell is checked <code>-O3</code> Flat size and business pass/total. Both modes are under 16,384 B when this section reports parity.</p>
    <div class="table-wrap">
      <table>
        <thead><tr><th>Contract</th>{head}</tr></thead>
        <tbody>{''.join(rows)}</tbody>
      </table>
    </div>
  </div>
"""


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--overlay", type=Path, default=None,
                    help="explicit results.json overlay for the latest snapshot (off by default)")
    ap.add_argument("--out", type=Path, default=OUT_HTML)
    ap.add_argument("--self-test", action="store_true", help="run focused checks, write nothing")
    args = ap.parse_args()
    if args.self_test:
        self_test()
        return
    data = collect_data(args.overlay)
    args.out.parent.mkdir(parents=True, exist_ok=True)
    payload = json.dumps(data, indent=2).replace("</", "<\\/")
    html = HTML_TEMPLATE.replace("__TOP30_SECTION__", top30_section())
    html = html.replace("__DASHBOARD_JSON__", payload)
    if "__TOP30_SECTION__" in html or "__DASHBOARD_JSON__" in html:
        raise ValueError("unreplaced dashboard template token")
    args.out.write_text(html, encoding="utf-8")
    print(f"Wrote {args.out} ({len(html):,} bytes, {len(data['snapshots'])} benchmark snapshots, "
          f"{len(data['corpus'])} corpus milestones)")


if __name__ == "__main__":
    main()
