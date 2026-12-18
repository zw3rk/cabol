#!/usr/bin/env python3
"""Top-30 Batches 1-3 + Wave 2A shootout runner (v0.7.0).

Compiles all 25 contracts x 5 CABOL-family languages at BOTH `-O3`
(checked) and `-O3 --unchecked` (full nine-class list, as in
comparison/v3-bench/run_bench.py), checks the Flat size envelope
(< 16,384 B), evaluates every scenario in vectors.py through the
pinned pluc, and asserts 100% accept/reject parity across all
5 languages x both modes for the business-logic vectors.
Structural envelope probes (wrong ScriptInfo purpose) assert in
checked mode only; their unchecked verdicts are recorded.

Writes results.json and RESULTS.md next to this file. Exit 0 only
when every cell compiles, fits, and matches every expected verdict
(business vectors in both modes). Exit 1 on any such failure,
2 on setup failure (missing/unpinned pluc or missing compiler).

Fee score: witness_bytes * txFeePerByte + memory * priceMemory +
cpu * priceSteps from ../v3-bench/protocol-parameters.json via
scripts/cost/fee.py, taken on the first accepting scenario of
each workload (a score, not a full transaction fee), exactly as
in v3-bench.
"""

from __future__ import annotations

import argparse
import concurrent.futures as cf
import json
import shutil
import subprocess
import sys
import tempfile
import time
from pathlib import Path
from typing import Optional

HERE = Path(__file__).resolve().parent
REPO = HERE.parents[1]
sys.path.insert(0, str(HERE))
sys.path.insert(0, str(REPO / "scripts"))

import vectors  # noqa: E402
from cost import contexts as C  # noqa: E402
from cost import evaluate as ev  # noqa: E402
from cost import fee  # noqa: E402

PINNED_PLUC_STORE = "yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0"
PINNED_PLUC_REV = "d35af1cca52894ca70a53b5a095fe9a1ded8cabd"

UNCHECKED_CLASSES = (
    "ledger-context", "fault-guards", "purpose", "payload-shape",
    "purpose-tag", "scriptinfo-payload", "txinfo-arity", "txoutref-walk",
    "field-kinds",
)
UNCHECKED_FLAG = "--unchecked=" + ",".join(UNCHECKED_CLASSES)

LANGS = [
    # key, label, extension
    ("cabol", "CABOL", ".cabol"),
    ("pascard", "PasCard", ".pascard"),
    ("adabasic", "AdaBasic", ".abas"),
    ("cardalog", "CardaLog", ".clog"),
    ("karda", "Karda", ".karda"),
]
SLUGS = list(vectors.WORKLOADS.keys())
SIZE_LIMIT = 16384


def probe_version(argv) -> str:
    try:
        proc = subprocess.run(argv, capture_output=True, text=True, timeout=30, check=False)
    except (FileNotFoundError, subprocess.TimeoutExpired, OSError):
        return ""
    return proc.stdout.strip() if proc.returncode == 0 else ""


def compile_argv(exe: Path, src: Path, out: Path, mode: str) -> list:
    argv = [str(exe), "compile", str(src)]
    if mode == "unchecked":
        argv.append(UNCHECKED_FLAG)
    argv += ["-O3", "-o", str(out)]
    return argv


def measure_cell(slug, lang_key, lang_label, ext, mode, bindir, pluc, work, params):
    src = HERE / "contracts" / f"{slug}-{lang_key}" / f"contract{ext}"
    cell = {
        "slug": slug, "lang": lang_key, "lang_label": lang_label,
        "mode": mode, "src": str(src.relative_to(REPO)),
        "status": "ok", "note": "",
        "flat_bytes": None, "witness_bytes": None, "text_bytes": None,
        "uplc_sha256": None, "compile_command": None,
        "business": [], "structural": [], "first_accept": None,
    }
    if not src.is_file():
        cell["status"] = "missing-source"
        return cell
    exe = bindir / lang_key
    if not exe.is_file():
        cell["status"] = "not-built"
        cell["note"] = f"compiler not found: {exe}"
        return cell
    out = work / f"{slug}-{lang_key}-{mode}.uplc"
    argv = compile_argv(exe, src, out, mode)
    cell["compile_command"] = argv
    t0 = time.perf_counter()
    proc = subprocess.run(argv, cwd=str(REPO), capture_output=True, text=True, timeout=300)
    cell["compile_s"] = round(time.perf_counter() - t0, 3)
    if proc.returncode != 0:
        cell["status"] = "compile-error"
        cell["note"] = ((proc.stderr or proc.stdout or "")[-1500:])
        return cell
    try:
        sizes = ev.script_sizes(out, pluc=pluc)
    except Exception as exc:  # pluc flat encoding failed
        cell["status"] = "measure-error"
        cell["note"] = str(exc)
        return cell
    cell["flat_bytes"] = sizes["flat_bytes"]
    cell["witness_bytes"] = sizes["witness_bytes"]
    cell["text_bytes"] = sizes["text_bytes"]
    cell["uplc_sha256"] = sizes["uplc_sha256"]

    def one(vec):
        r = ev.evaluate_arg(out, C.render_arg(vec.ctx), pluc=pluc, timeout=120)
        exp = "accept" if vec.accept else "reject"
        return {
            "name": vec.name, "expected": exp, "verdict": r["verdict"],
            "reject_kind": r["reject_kind"], "cpu": r["cpu"],
            "memory": r["memory"],
            "ok": r["verdict"] == exp,
            "diagnostic": (r.get("diagnostic") or "")[:200],
        }

    with cf.ThreadPoolExecutor(max_workers=4) as pool:
        cell["business"] = list(pool.map(one, vectors.WORKLOADS[slug]()))
        cell["structural"] = list(pool.map(one, vectors.STRUCTURAL[slug]()))

    for row in cell["business"]:
        if row["expected"] == "accept" and row["verdict"] == "accept":
            row_fee = fee.fee_lovelace(
                size_bytes=cell["witness_bytes"], memory=row["memory"],
                cpu=row["cpu"], per_byte=params["txFeePerByte"],
                price_memory=params["priceMemory"],
                price_steps=params["priceSteps"])
            cell["first_accept"] = {
                "name": row["name"], "cpu": row["cpu"],
                "memory": row["memory"], "fee_lovelace": row_fee,
            }
            break
    return cell


def cell_failures(cells) -> list:
    reasons = []
    for c in cells:
        where = f"{c['slug']}-{c['lang']} [{c['mode']}]"
        if c["status"] != "ok":
            reasons.append(f"{where}: {c['status']}" + (f" — {c['note'][:200]}" if c["note"] else ""))
            continue
        if c["flat_bytes"] is not None and c["flat_bytes"] >= SIZE_LIMIT:
            reasons.append(f"{where}: flat {c['flat_bytes']} B >= {SIZE_LIMIT} B envelope")
        bad = [r["name"] for r in c["business"] if not r["ok"]]
        if bad:
            reasons.append(f"{where}: business verdict mismatches: {', '.join(bad)}")
        bad_s = [r["name"] for r in c["structural"] if not r["ok"]]
        if bad_s and c["mode"] == "checked":
            reasons.append(f"{where}: structural (checked) mismatches: {', '.join(bad_s)}")
    return reasons


def fmt(n) -> str:
    return "-" if n is None else f"{n:,}"


def build_report(cells, env, failures) -> str:
    by = {(c["slug"], c["lang"], c["mode"]): c for c in cells}
    lines = []
    w = lines.append
    w("# Top-30 Batches 1-3 + Wave 2A shootout results (v0.7.0, 25/30)\n")
    w("Twenty-five permissive Plutus V3 contracts x five CABOL-family languages, "
      "compiled at `-O3` (checked) and `-O3 --unchecked`, evaluated through "
      "pinned `pluc` on the shared wire vectors in `vectors.py`.\n")
    w(f"- Result: **{'PASS' if not failures else 'FAIL'}**"
      + ("" if not failures else f" ({len(failures)} failure(s), see below)"))
    w(f"- Evaluator: `{env['pluc_version']}` — `{env['pluc_path']}`")
    w(f"  - sha256 `{env['pluc_sha256']}`, pinned store {env['pluc_pinned_store']}, "
      f"rev `{env['pluc_rev']}`")
    w(f"- Git HEAD: `{env['git_head']}`")
    w(f"- Protocol parameters: `{env['parameters_path']}` (sha256 `{env['parameters_sha256']}`)")
    w("- Compile (checked): `<exe> compile SRC -O3 -o OUT.uplc`")
    w(f"- Compile (unchecked): `<exe> compile SRC {UNCHECKED_FLAG} -O3 -o OUT.uplc`")
    w("- Fee score (first accept): witness_bytes * txFeePerByte + memory * "
      "priceMemory + cpu * priceSteps (scripts/cost/fee.py); a score, not a "
      "full transaction fee. Rejecting runs print no budget in pluc.\n")

    w("## Size and first-accept cost by contract and language\n")
    hdr = "| Contract | Lang | Flat checked | Flat unchecked | Saved | Fee checked | Fee unchecked |"
    w(hdr)
    w("|---|---|---:|---:|---:|---:|---:|")
    for slug in SLUGS:
        for lang_key, lang_label, _ext in LANGS:
            a = by.get((slug, lang_key, "checked"))
            b = by.get((slug, lang_key, "unchecked"))
            if a is None or b is None or a["flat_bytes"] is None or b["flat_bytes"] is None:
                w(f"| {slug} | {lang_label} | - | - | - | - | - |")
                continue
            saved = a["flat_bytes"] - b["flat_bytes"]
            fa = a["first_accept"]["fee_lovelace"] if a["first_accept"] else "-"
            fb = b["first_accept"]["fee_lovelace"] if b["first_accept"] else "-"
            w(f"| {slug} | {lang_label} | {a['flat_bytes']:,} | {b['flat_bytes']:,} "
              f"| {saved:+,} | {fa} | {fb} |")
    w("")

    w("## First-accept CPU / memory (checked, then unchecked)\n")
    w("| Contract | Lang | CPU checked | Mem checked | CPU unchecked | Mem unchecked |")
    w("|---|---|---:|---:|---:|---:|")
    for slug in SLUGS:
        for lang_key, lang_label, _ext in LANGS:
            a = by.get((slug, lang_key, "checked"))
            b = by.get((slug, lang_key, "unchecked"))
            def cell_cpu_mem(c):
                if c is None or not c["first_accept"]:
                    return "-", "-"
                return fmt(c["first_accept"]["cpu"]), fmt(c["first_accept"]["memory"])
            ca, ma = cell_cpu_mem(a)
            cb, mb = cell_cpu_mem(b)
            w(f"| {slug} | {lang_label} | {ca} | {ma} | {cb} | {mb} |")
    w("")

    w("## Verdict parity (business vectors, both modes; structural, checked)\n")
    w("Each cell shows business pass/total (checked = unchecked required) and "
      "structural pass/total in checked mode. Unchecked structural verdicts are "
      "recorded in results.json without gating.\n")
    w("| Contract | Lang | Business checked | Business unchecked | Structural checked |")
    w("|---|---|---|---|---|")
    for slug in SLUGS:
        for lang_key, lang_label, _ext in LANGS:
            a = by.get((slug, lang_key, "checked"))
            b = by.get((slug, lang_key, "unchecked"))
            def counts(c, key):
                if c is None or c["status"] != "ok":
                    return "-"
                rows = c[key]
                return f"{sum(r['ok'] for r in rows)}/{len(rows)}"
            w(f"| {slug} | {lang_label} | {counts(a, 'business')} | "
              f"{counts(b, 'business')} | {counts(a, 'structural')} |")
    w("")
    if failures:
        w("## Failures\n")
        for f in failures:
            w(f"- {f}")
        w("")
    w("## Notes\n")
    w("- Flat = `pluc --output-format flat` byte length; witness = double-CBOR "
      "wrap of the Flat bytes (CIP-57 compiledCode). Envelope: Flat < 16,384 B.")
    w("- Business vectors must match in both modes (100% parity claim); "
      "structural wrong-purpose probes assert in checked mode only.")
    w("- Regenerate: `nix develop -c python3 comparison/v3-bench-top30/run_top30.py`")
    w("")
    return "\n".join(lines)


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--pluc", default="pluc")
    ap.add_argument("--allow-unpinned-pluc", action="store_true",
                    help="tolerate a pluc outside the pinned store path (not for publication)")
    ap.add_argument("--bin-dir", default=None,
                    help="directory holding cabol/pascard/adabasic/cardalog/karda "
                         "(default: _build/install/default/bin)")
    ap.add_argument("--out-dir", default=None,
                    help="scratch dir for .uplc artifacts (default: temp dir)")
    args = ap.parse_args()

    pluc_real = Path(shutil.which(args.pluc) or args.pluc)
    try:
        pluc_real = pluc_real.resolve()
    except OSError:
        pass
    if not pluc_real.is_file():
        print(f"refusing: pluc {args.pluc} not found (resolved: {pluc_real}); "
              "run inside `nix develop` so the pinned pluc is on PATH", file=sys.stderr)
        return 2
    pinned = PINNED_PLUC_STORE in str(pluc_real)
    if not pinned and not args.allow_unpinned_pluc:
        print(f"refusing: pluc {pluc_real} is not the pinned {PINNED_PLUC_STORE}; "
              "run inside `nix develop` or pass --allow-unpinned-pluc", file=sys.stderr)
        return 2

    bindir = Path(args.bin_dir) if args.bin_dir else REPO / "_build/install/default/bin"
    missing = [lang for lang, _label, _ext in LANGS if not (bindir / lang).is_file()]
    if missing:
        print(f"refusing: compilers missing in {bindir}: {', '.join(missing)}; "
              "build with `nix develop -c dune build` and install, or pass --bin-dir",
              file=sys.stderr)
        return 2

    params_path = HERE.parent / "v3-bench" / "protocol-parameters.json"
    params = fee.load_parameters(params_path)
    env = {
        "pluc_path": str(pluc_real),
        "pluc_version": (probe_version([str(pluc_real), "--version"]).splitlines() or [""])[0],
        "pluc_sha256": fee.sha256_file(pluc_real),
        "pluc_pinned_store": pinned,
        "pluc_rev": PINNED_PLUC_REV,
        "git_head": probe_version(["git", "-C", str(REPO), "rev-parse", "HEAD"]),
        "parameters_path": params["path"],
        "parameters_sha256": params["sha256"],
        "unchecked_flag": UNCHECKED_FLAG,
        "unchecked_classes": list(UNCHECKED_CLASSES),
        "size_limit_flat_bytes": SIZE_LIMIT,
        "bindir": str(bindir),
        "compiler_versions": {
            lang: (probe_version([str(bindir / lang), "--version"]).splitlines() or [""])[0]
            for lang, _label, _ext in LANGS
        },
    }

    work_root = Path(args.out_dir) if args.out_dir else Path(tempfile.mkdtemp(prefix="top30-"))
    work_root.mkdir(parents=True, exist_ok=True)
    cells = []
    for slug in SLUGS:
        for lang_key, lang_label, ext in LANGS:
            for mode in ("checked", "unchecked"):
                cell = measure_cell(slug, lang_key, lang_label, ext, mode,
                                      bindir, str(pluc_real), work_root, params)
                cells.append(cell)
                biz = cell["business"]
                ok_n = sum(r["ok"] for r in biz)
                print(f"{slug}-{lang_key} [{mode}] status={cell['status']} "
                      f"flat={cell['flat_bytes']} business={ok_n}/{len(biz)}",
                      flush=True)
    failures = cell_failures(cells)
    results = {"env": env, "failures": failures, "cells": cells}
    (HERE / "results.json").write_text(json.dumps(results, indent=2) + "\n")
    (HERE / "RESULTS.md").write_text(build_report(cells, env, failures))
    if failures:
        print("\nFAIL:", file=sys.stderr)
        for f in failures:
            print(f"  - {f}", file=sys.stderr)
        return 1
    print("\nPASS: 100% business parity in both modes, all cells < 16384 B flat.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
