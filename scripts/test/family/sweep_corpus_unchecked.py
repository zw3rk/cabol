#!/usr/bin/env python3
"""Checked vs --unchecked -O3 Flat-size sweep over all 735 corpus deployments.

Enumerates the 155 CABOL deployments (one per unit in
``cabol_corpus_batteries.BATTERIES``, parameterized by
``run_cabol_corpus_batteries.params_sidecar``) and the 580 sibling
deployments (PasCard 144, AdaBasic 130, CardaLog 151, Karda 155, via
``check_corpus_flat.parameters`` over the four sibling ledgers, skipping
RECORDED-GAP records). Each deployment is compiled at -O3 in both modes
-- default checked, and ``--unchecked`` with the full nine-class flag from
``comparison/v3-bench/run_bench.py`` -- and the pinned ``pluc`` Flat size
is recorded. Slow units are scheduled first in a thread pool.

A representative value-level parity pass then evaluates business-logic
battery vectors (accepting and genuinely rejecting rows; purpose and
envelope-malformed probes excluded, see ``business_vectors``) through
both compiled modes with the pinned ``pluc`` and requires agreement.

Outputs (defaults):
  comparison/v3-bench/results/wave4e/corpus-735-unchecked.json
  comparison/v3-bench/results/wave4e/CORPUS-735-UNCHECKED.md

Usage:
  nix develop -c dune build -j 1
  nix develop -c python3 scripts/test/family/sweep_corpus_unchecked.py
"""

from __future__ import annotations

import argparse
import concurrent.futures
import hashlib
import importlib.util
import json
import statistics
import subprocess
import sys
import tempfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import check_corpus_flat as cf  # noqa: E402

ROOT = cf.ROOT
parity = cf.parity
B = parity.B
R = parity.R
LIMIT = cf.LIMIT
UNCHECKED_FLAG = (
    "--unchecked=ledger-context,fault-guards,purpose,payload-shape,"
    "purpose-tag,scriptinfo-payload,txinfo-arity,txoutref-walk,field-kinds"
)
SLOW_CODES = {"CU-132", "CU-012", "CU-043", "CU-059",
              "CU-128", "CU-162", "CU-176", "CU-229"}
FLAGSHIP_CODES = ["CU-059", "CU-128", "CU-162", "CU-176", "CU-229"]
# (language, unit code) parity selections: every flagship unit in each
# language where it is compiled (FAITHFUL or PARTIAL), plus samples
# across all five compilers.
PARITY_SELECTION = [
    ("pascard", "CU-059"), ("karda", "CU-128"), ("cardalog", "CU-128"),
    ("cabol", "CU-162"), ("pascard", "CU-162"), ("adabasic", "CU-162"),
    ("cardalog", "CU-162"), ("karda", "CU-162"),
    ("cabol", "CU-176"), ("pascard", "CU-176"), ("adabasic", "CU-176"),
    ("cardalog", "CU-176"), ("karda", "CU-176"),
    ("cabol", "CU-229"), ("pascard", "CU-229"), ("cardalog", "CU-229"),
    ("cabol", "CU-001"), ("pascard", "CU-001"), ("adabasic", "CU-001"),
    ("cardalog", "CU-001"), ("karda", "CU-001"),
    ("adabasic", "CU-062"), ("cabol", "CU-005"), ("karda", "CU-005"),
    ("adabasic", "CU-012"), ("karda", "CU-012"),
]
ENVELOPE_WORDS = ("malformed", "purpose", "no datum", "non-list",
                  "wrong-purpose")


def exe_for(lang, bin_dir):
    if bin_dir:
        return bin_dir / ("cabol" if lang == "cabol" else lang)
    if lang == "cabol":
        return ROOT / "_build/default/src/cabol.exe"
    return ROOT / "_build/default/src" / lang / f"{lang}_main.exe"


def deployments():
    """All 735 (language, unit, source, params, record_class) deployments."""
    out = []
    for lang, (ext, ledger) in cf.LANGUAGES.items():
        records = [json.loads(line)
                   for line in ledger.read_text().splitlines() if line.strip()]
        units = {r["unit"] for r in records}
        if len(units) != len(records) or units != set(B.BATTERIES):
            raise ValueError(f"{ledger} must cover each registered unit once")
        for record in records:
            if record["class"] == "RECORDED-GAP":
                continue
            source = parity.CORPUS / record["unit"] / f"{record['unit']}.{ext}"
            for params in cf.parameters(lang, record):
                out.append((lang, record["unit"], source, params,
                            record["class"]))
    for unit in sorted(B.BATTERIES):
        sidecar = R.params_sidecar(unit)
        out.append(("cabol", unit, parity.CORPUS / unit / f"{unit}.cabol",
                    Path(sidecar) if sidecar else None, "FAITHFUL"))
    counts = {}
    for lang, *_ in out:
        counts[lang] = counts.get(lang, 0) + 1
    expected = {"cabol": 155, "pascard": 144, "adabasic": 130,
                "cardalog": 151, "karda": 155}
    if counts != expected or len(out) != 735:
        raise ValueError(f"deployment counts {counts} != {expected}")
    return out


def compile_argv(lang, exe, source, params, out, unchecked):
    """Per-language argv mirroring check_corpus_flat.measure (and, for
    CABOL, test_cabol_cir_parity.compile_route without the backend flag);
    --unchecked is inserted right after the source, as in run_bench."""
    flags = [] if params is None else ["--params", str(params)]
    if lang == "cabol":
        argv = [str(exe), "compile", "-I", str(parity.COPYBOOKS),
                str(source), "-O", "3", "-o", str(out), *flags]
    elif lang == "karda":
        argv = [str(exe), "compile", "-O", "3", *flags,
                str(source), "-o", str(out)]
    elif lang == "adabasic":
        argv = [str(exe), "compile", "-O", "3", str(source), *flags,
                "-o", str(out)]
    else:
        argv = [str(exe), "compile", str(source), "-O", "3",
                "-o", str(out), *flags]
    if unchecked:
        argv.insert(argv.index(str(source)) + 1, UNCHECKED_FLAG)
    return argv


def compile_and_measure(lang, exe, source, params, out, unchecked,
                        pluc, timeout):
    out = Path(out)
    out.unlink(missing_ok=True)
    argv = compile_argv(lang, exe, source, params, out, unchecked)
    subprocess.run(argv, cwd=ROOT, capture_output=True, timeout=timeout,
                   check=True)
    encoded = subprocess.run(
        [pluc, "--echo", "--output-format", "flat", str(out)],
        capture_output=True, timeout=120, check=True)
    if not encoded.stdout:
        raise ValueError("empty Flat encoding")
    sha = hashlib.sha256(out.read_bytes()).hexdigest()
    return len(encoded.stdout), sha


def params_label(params):
    return params.name if params else "default"


def sweep(items, bin_dir, pluc, work, jobs, timeout):
    """Compile every deployment in both modes; slow units first."""
    ordered = sorted(items, key=lambda d: (
        0 if d[1][:6] in SLOW_CODES else 1, d[0], d[1], params_label(d[3])))
    uplcs = {}

    def run_one(index, dep):
        lang, unit, source, params, cls = dep
        exe = exe_for(lang, bin_dir)
        stem = work / f"{index:04d}-{lang}-{unit}-{params_label(params)}"
        checked_uplc, unchecked_uplc = (Path(f"{stem}.checked.uplc"),
                                        Path(f"{stem}.unchecked.uplc"))
        checked, checked_sha = compile_and_measure(
            lang, exe, source, params, checked_uplc, False, pluc, timeout)
        unchecked, unchecked_sha = compile_and_measure(
            lang, exe, source, params, unchecked_uplc, True, pluc, timeout)
        uplcs[(lang, unit, params_label(params), "checked")] = checked_uplc
        uplcs[(lang, unit, params_label(params), "unchecked")] = unchecked_uplc
        delta = checked - unchecked
        return {
            "language": lang, "unit": unit, "class": cls,
            "params_label": params_label(params),
            "params": str(params.relative_to(ROOT)) if params else None,
            "checked_flat": checked, "unchecked_flat": unchecked,
            "delta_bytes": delta,
            "delta_pct": round(100.0 * delta / checked, 4) if checked else 0.0,
            "checked_uplc_sha256": checked_sha,
            "unchecked_uplc_sha256": unchecked_sha,
        }

    records, errors = [], []
    with concurrent.futures.ThreadPoolExecutor(max_workers=jobs) as pool:
        futures = {pool.submit(run_one, i, dep): dep
                   for i, dep in enumerate(ordered)}
        for done, fut in enumerate(concurrent.futures.as_completed(futures), 1):
            dep = futures[fut]
            try:
                rec = fut.result()
                records.append(rec)
                print(f"[{done}/{len(ordered)}] {rec['language']}/{rec['unit']} "
                      f"checked={rec['checked_flat']} "
                      f"unchecked={rec['unchecked_flat']} "
                      f"delta={rec['delta_bytes']}", flush=True)
            except Exception as exc:  # keep sweeping; reported at the end
                detail = getattr(exc, "stderr", b"") or str(exc).encode()
                errors.append({"language": dep[0], "unit": dep[1],
                               "params_label": params_label(dep[3]),
                               "error": detail.decode(errors="replace")[-800:]})
                print(f"[{done}/{len(ordered)}] FAIL {dep[0]}/{dep[1]}: {exc}",
                      flush=True)
    records.sort(key=lambda r: (r["language"], r["unit"], r["params_label"]))
    return records, errors, uplcs


def stats(rows):
    c = [r["checked_flat"] for r in rows]
    u = [r["unchecked_flat"] for r in rows]
    return {
        "deployments": len(rows),
        "checked_total": sum(c), "unchecked_total": sum(u),
        "saved_bytes": sum(c) - sum(u),
        "reduction_pct": round(100.0 * (sum(c) - sum(u)) / sum(c), 4) if c else 0.0,
        "checked_median": statistics.median(c) if c else 0,
        "unchecked_median": statistics.median(u) if u else 0,
        "checked_mean": round(statistics.mean(c), 2) if c else 0.0,
        "unchecked_mean": round(statistics.mean(u), 2) if u else 0.0,
        "checked_max": max(c) if c else 0, "unchecked_max": max(u) if u else 0,
        "checked_below_limit": sum(1 for x in c if x < LIMIT),
        "unchecked_below_limit": sum(1 for x in u if x < LIMIT),
    }


def nonshrinking_reason(rec):
    if rec["delta_bytes"] > 0:
        return ""
    if rec["checked_uplc_sha256"] == rec["unchecked_uplc_sha256"]:
        return ("identical UPLC (sha256 equal): --unchecked elided no code "
                "in this deployment (no envelope/guard code remained at -O3)")
    if rec["delta_bytes"] == 0:
        return ("same Flat size, UPLC differs (sha256 differs): elision "
                "offset by relabeling/layout in this deployment")
    return ("grew under --unchecked (UPLC differs): elision changed "
            "optimizer sharing/layout adversely in this deployment")


def ledger_records():
    out = {}
    for lang, (_ext, ledger) in cf.LANGUAGES.items():
        out[lang] = {r["unit"]: r for r in
                     (json.loads(line) for line in
                      ledger.read_text().splitlines() if line.strip())}
    return out


def resolve_unit(lang, code, ledgers):
    if lang == "cabol":
        return next(u for u in B.BATTERIES if u.startswith(code))
    return next(u for u in ledgers[lang] if u.startswith(code))


def load_python_battery(lang, record):
    """adabasic/cardalog `cases`: (name, data, datum, redeemer, orig, art)."""
    battery = record.get("battery")
    if isinstance(battery, dict):
        path = (ROOT / "test" / lang / "corpus_batteries" / battery["file"])
    else:
        path = ROOT / battery
    sys.path.insert(0, str(path.parent))
    spec = importlib.util.spec_from_file_location(
        f"sweep_battery_{lang}_{path.stem}", path)
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    # The battery's own deployment params, when it defines them (cardalog
    # SIDECAR on disk; adabasic _sidecar generated at import). Batteries
    # without either compile with no --params.
    params = None
    for attr in ("SIDECAR", "_sidecar"):
        candidate = getattr(mod, attr, None)
        if candidate and Path(candidate).is_file():
            params = Path(candidate)
            break
    return [(name, data, orig, art, params)
            for name, data, _dt, _rd, orig, art in mod.cases]


def business_vectors(lang, unit, ledgers):
    """(name, arg, expected, params_override) business-logic vectors only:
    original and artifact verdicts agree, kind is wire (CABOL), and the
    row is not a purpose or envelope-malformed probe."""
    vectors = []
    if lang == "cabol":
        for row in B.BATTERIES[unit]:
            if row["kind"] != "wire" or row["expect_original"] != row["expect_cabol"]:
                continue
            text = f"{row['battery']} {row.get('note', '')}".lower()
            if any(w in text for w in ENVELOPE_WORDS):
                continue
            sidecar = R.params_sidecar(unit)
            vectors.append((row["battery"], parity.C.render_arg(row["ctx"]),
                            row["expect_cabol"],
                            Path(sidecar) if sidecar else None))
        return vectors
    record = ledgers[lang][unit]
    if lang in ("adabasic", "cardalog"):
        for name, data, orig, art, params in load_python_battery(lang, record):
            if orig != art or any(w in name.lower() for w in ENVELOPE_WORDS):
                continue
            vectors.append((name, parity.C.render_arg(data),
                            art.upper(), params))
        return vectors
    battery = (cf.LEDGERS / record["battery"]).with_suffix(".json")
    spec = json.loads(battery.read_text())
    for row in spec["rows"]:
        art = row.get("artifact_verdict") or row.get("artifact")
        orig = row.get("original_verdict") or row.get("expect")
        text = f"{row['name']} {row.get('why', '')}".lower()
        # NB: karda rows carry a legitimate `purpose` field naming the
        # row's own purpose; wrong-purpose probes are caught by the
        # purpose-word filter below, not by that field.
        if orig != art or row.get("non_wire"):
            continue
        if any(w in text for w in ENVELOPE_WORDS):
            continue
        override = row.get("params") or spec.get("params")
        params = ROOT / override if override else None
        vectors.append((row["name"], row["arg"], art.upper(), params))
    return vectors


def verify_parity(items, uplcs, bin_dir, pluc, work, jobs, timeout, ledgers):
    """Evaluate business vectors under both modes; require agreement."""
    selections = []
    needed = {}
    for lang, code in PARITY_SELECTION:
        unit = resolve_unit(lang, code, ledgers)
        record_class = ("FAITHFUL" if lang == "cabol"
                        else ledgers[lang][unit]["class"])
        if record_class == "RECORDED-GAP":
            raise ValueError(f"{lang}/{unit} is RECORDED-GAP, not compiled")
        if not any(d[0] == lang and d[1] == unit for d in items):
            raise ValueError(f"{lang}/{unit} has no deployment")
        vectors = business_vectors(lang, unit, ledgers)
        if not vectors:
            raise ValueError(f"{lang}/{unit}: no business-logic vectors")
        selections.append((lang, unit, vectors))
        for _name, _arg, _exp, params in vectors:
            for mode in ("checked", "unchecked"):
                key = (lang, unit, params_label(params), mode)
                if key not in uplcs:
                    needed[key] = (lang, unit, params)
    for key, (lang, unit, params) in needed.items():
        out = work / f"parity-{lang}-{unit}-{key[2]}-{key[3]}.uplc"
        _size, _sha = compile_and_measure(
            lang, exe_for(lang, bin_dir),
            parity.CORPUS / unit / f"{unit}.{cf.LANGUAGES[lang][0]}"
            if lang != "cabol" else parity.CORPUS / unit / f"{unit}.cabol",
            params, out, key[3] == "unchecked", pluc, timeout)
        uplcs[key] = out

    def run_one(job):
        lang, unit, name, arg, _exp, params = job
        verdicts = {}
        for mode in ("checked", "unchecked"):
            uplc = uplcs[(lang, unit, params_label(params), mode)]
            verdicts[mode] = parity.eval_script(pluc, uplc, arg, 120)[0]
        return lang, unit, name, _exp, verdicts

    jobs_list = []
    for lang, unit, vectors in selections:
        for name, arg, expected, params in vectors:
            jobs_list.append((lang, unit, name, arg, expected, params))
    rows = []
    with concurrent.futures.ThreadPoolExecutor(max_workers=jobs) as pool:
        for row in pool.map(run_one, jobs_list):
            rows.append(row)
    per_selection, disagreements = [], []
    for lang, unit, vectors in selections:
        sel = [r for r in rows if r[0] == lang and r[1] == unit]
        bad = [r for r in sel
               if r[4]["checked"] != r[4]["unchecked"]
               or r[4]["checked"] != r[3]]
        per_selection.append({
            "language": lang, "unit": unit, "vectors": len(sel),
            "accept": sum(1 for r in sel if r[3] == "ACCEPT"),
            "reject": sum(1 for r in sel if r[3] == "REJECT"),
            "agree": len(sel) - len(bad), "disagree": len(bad)})
        disagreements.extend(
            {"language": r[0], "unit": r[1], "case": r[2],
             "expected": r[3], "checked": r[4]["checked"],
             "unchecked": r[4]["unchecked"]} for r in bad)
    total = sum(s["vectors"] for s in per_selection)
    agree = sum(s["agree"] for s in per_selection)
    return {
        "selections": per_selection, "disagreements": disagreements,
        "vectors_total": total, "vectors_agree": agree,
        "agreement_pct": round(100.0 * agree / total, 4) if total else 0.0,
        "accept_vectors": sum(s["accept"] for s in per_selection),
        "reject_vectors": sum(s["reject"] for s in per_selection),
        "filter": ("original==artifact verdicts, CABOL kind=wire only, "
                   "excluding purpose/envelope-malformed/non_wire rows"),
    }, rows


def fmt_int(value):
    return f"{int(round(float(value))):,}"


def write_report(path_md, payload, records, parity_result):
    overall = payload["summary"]["overall"]
    per_lang = payload["summary"]["per_language"]
    ranked = sorted(records, key=lambda r: -r["delta_bytes"])
    rank_of = {id(r): i + 1 for i, r in enumerate(ranked)}
    lines = [
        "# Corpus 735 checked vs --unchecked -O3 sweep",
        "",
        "All 155 CABOL deployments plus the 580 sibling deployments "
        "(PasCard 144, AdaBasic 130, CardaLog 151, Karda 155) compiled at "
        f"-O3 in both modes. `--unchecked` flag: `{UNCHECKED_FLAG}`. "
        f"Flat sizes measured with pinned pluc `--echo --output-format flat` "
        f"(`{payload['meta']['pluc']}`), git `{payload['meta']['git_head']}`.",
        "",
        f"Deployments below {LIMIT:,} Flat bytes: "
        f"{overall['checked_below_limit']}/{overall['deployments']} checked, "
        f"{overall['unchecked_below_limit']}/{overall['deployments']} --unchecked. "
        f"Compile errors: {len(payload['errors'])}.",
        "",
        "## Per-language summary",
        "",
        "| Language | Deployments | Checked total | --unchecked total | Saved | Reduction | Checked median | --unchecked median | Checked mean | --unchecked mean | Checked max | --unchecked max | <16,384 checked | <16,384 --unchecked |",
        "|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|",
    ]
    for lang in ("cabol", "pascard", "adabasic", "cardalog", "karda"):
        s = per_lang[lang]
        lines.append(
            f"| {lang} | {s['deployments']} | {fmt_int(s['checked_total'])} | "
            f"{fmt_int(s['unchecked_total'])} | {fmt_int(s['saved_bytes'])} | "
            f"{s['reduction_pct']:.2f}% | {fmt_int(s['checked_median'])} | "
            f"{fmt_int(s['unchecked_median'])} | {fmt_int(s['checked_mean'])} | "
            f"{fmt_int(s['unchecked_mean'])} | {fmt_int(s['checked_max'])} | "
            f"{fmt_int(s['unchecked_max'])} | {s['checked_below_limit']}/{s['deployments']} | "
            f"{s['unchecked_below_limit']}/{s['deployments']} |")
    s = overall
    lines.append(
        f"| **all** | **{s['deployments']}** | **{fmt_int(s['checked_total'])}** | "
        f"**{fmt_int(s['unchecked_total'])}** | **{fmt_int(s['saved_bytes'])}** | "
        f"**{s['reduction_pct']:.2f}%** | **{fmt_int(s['checked_median'])}** | "
        f"**{fmt_int(s['unchecked_median'])}** | **{fmt_int(s['checked_mean'])}** | "
        f"**{fmt_int(s['unchecked_mean'])}** | **{fmt_int(s['checked_max'])}** | "
        f"**{fmt_int(s['unchecked_max'])}** | **{s['checked_below_limit']}/{s['deployments']}** | "
        f"**{s['unchecked_below_limit']}/{s['deployments']}** |")
    lines += ["", "## Top 15 biggest byte reductions", "",
              "| Rank | Language | Unit | Params | Checked | --unchecked | Saved | Saved % |",
              "|---:|---|---|---|---:|---:|---:|---:|"]
    for i, rec in enumerate(ranked[:15], 1):
        lines.append(
            f"| {i} | {rec['language']} | {rec['unit']} | {rec['params_label']} | "
            f"{fmt_int(rec['checked_flat'])} | {fmt_int(rec['unchecked_flat'])} | "
            f"{fmt_int(rec['delta_bytes'])} | {rec['delta_pct']:.2f}% |")
    lines += ["", "## Flagship units", "",
              "| Language | Unit | Checked | --unchecked | Saved | Saved % | Overall rank (of 735) |",
              "|---|---|---:|---:|---:|---:|---:|"]
    for rec in sorted((r for r in records
                       if r["unit"][:6] in FLAGSHIP_CODES),
                      key=lambda r: (r["unit"], r["language"], r["params_label"])):
        lines.append(
            f"| {rec['language']} | {rec['unit']} | {fmt_int(rec['checked_flat'])} | "
            f"{fmt_int(rec['unchecked_flat'])} | {fmt_int(rec['delta_bytes'])} | "
            f"{rec['delta_pct']:.2f}% | {rank_of[id(rec)]} |")
    lines += ["", "## Deployments that did not shrink under --unchecked", ""]
    flat = [r for r in records if r["delta_bytes"] <= 0]
    if flat:
        lines.append(f"{len(flat)} of {len(records)} deployments had zero or "
                     "negative delta (full per-deployment rows, with these "
                     "reasons, are in corpus-735-unchecked.json):")
        lines += ["", "| Language | Unit | Params | Checked | --unchecked | Delta | Reason |",
                  "|---|---|---|---:|---:|---:|---|"]
        for rec in flat:
            lines.append(
                f"| {rec['language']} | {rec['unit']} | {rec['params_label']} | "
                f"{fmt_int(rec['checked_flat'])} | {fmt_int(rec['unchecked_flat'])} | "
                f"{rec['delta_bytes']} | {nonshrinking_reason(rec)} |")
    else:
        lines.append("None: every deployment shrank.")
    lines += ["", "## Value-level parity (checked -O3 vs --unchecked -O3)", ""]
    if parity_result is None:
        lines.append("Not run (`--skip-parity`).")
    else:
        lines.append(
            f"{parity_result['vectors_agree']}/{parity_result['vectors_total']} "
            f"business-logic vectors agree ({parity_result['agreement_pct']:.2f}%): "
            f"{parity_result['accept_vectors']} accept, "
            f"{parity_result['reject_vectors']} reject. Filter: "
            f"{parity_result['filter']}.")
        lines += ["", "| Language | Unit | Vectors | Accept | Reject | Agree | Disagree |",
                  "|---|---|---:|---:|---:|---:|---:|"]
        for sel in parity_result["selections"]:
            lines.append(
                f"| {sel['language']} | {sel['unit']} | {sel['vectors']} | "
                f"{sel['accept']} | {sel['reject']} | {sel['agree']} | {sel['disagree']} |")
        if parity_result["disagreements"]:
            lines += ["", "Disagreements:"]
            for d in parity_result["disagreements"]:
                lines.append(f"- {d['language']}/{d['unit']} {d['case']}: "
                             f"expected {d['expected']}, checked "
                             f"{d['checked']}, --unchecked {d['unchecked']}")
    lines += ["", "Per-deployment rows, UPLC sha256 values, errors, and the "
              "parity detail are in `corpus-735-unchecked.json`.", ""]
    path_md.write_text("\n".join(lines))


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--bin-dir", type=Path)
    parser.add_argument("--jobs", type=int, default=4)
    parser.add_argument("--timeout", type=int, default=1800,
                        help="per-compile timeout in seconds")
    parser.add_argument("--skip-parity", action="store_true")
    parser.add_argument("--verify-parity", action="store_true",
                        help="run the parity pass (default; kept for symmetry)")
    parser.add_argument("--out-json", type=Path,
                        default=ROOT / "comparison/v3-bench/results/wave4e/corpus-735-unchecked.json")
    parser.add_argument("--out-md", type=Path,
                        default=ROOT / "comparison/v3-bench/results/wave4e/CORPUS-735-UNCHECKED.md")
    args = parser.parse_args()
    pluc = parity.resolve_pluc()
    if not pluc:
        parser.error("provide the pinned pluc via CABOL_PLUC")
    for lang in ("cabol", "pascard", "adabasic", "cardalog", "karda"):
        exe = exe_for(lang, args.bin_dir)
        if not exe.is_file():
            parser.error(f"compiler not built: {exe} (run: nix develop -c dune build -j 1)")
    items = deployments()
    ledgers = ledger_records()
    git_head = subprocess.run(["git", "rev-parse", "HEAD"], cwd=ROOT,
                              capture_output=True, text=True).stdout.strip()
    with tempfile.TemporaryDirectory(prefix="corpus735-") as temp:
        work = Path(temp)
        records, errors, uplcs = sweep(items, args.bin_dir, pluc, work,
                                       args.jobs, args.timeout)
        parity_result = None
        if not args.skip_parity:
            parity_result, _rows = verify_parity(
                items, uplcs, args.bin_dir, pluc, work, args.jobs,
                args.timeout, ledgers)
    payload = {
        "meta": {"git_head": git_head, "pluc": pluc,
                 "unchecked_flag": UNCHECKED_FLAG, "opt_level": 3,
                 "limit_bytes": LIMIT, "jobs": args.jobs,
                 "compile_timeout_s": args.timeout},
        "summary": {
            "overall": stats(records),
            "per_language": {lang: stats([r for r in records
                                           if r["language"] == lang])
                             for lang in ("cabol", "pascard", "adabasic",
                                          "cardalog", "karda")},
        },
        "deployments": records, "errors": errors, "parity": parity_result,
    }
    args.out_json.parent.mkdir(parents=True, exist_ok=True)
    args.out_json.write_text(json.dumps(payload, indent=1) + "\n")
    write_report(args.out_md, payload, records, parity_result)
    overall = payload["summary"]["overall"]
    print(f"overall: {overall['checked_below_limit']}/{overall['deployments']} checked, "
          f"{overall['unchecked_below_limit']}/{overall['deployments']} --unchecked below {LIMIT}; "
          f"saved {overall['saved_bytes']} bytes ({overall['reduction_pct']}%)")
    if parity_result:
        print(f"parity: {parity_result['vectors_agree']}/"
              f"{parity_result['vectors_total']} vectors agree")
    failed = bool(errors) or len(records) != 735
    failed |= any(r["checked_flat"] >= LIMIT or r["unchecked_flat"] >= LIMIT
                  for r in records)
    failed |= bool(parity_result and parity_result["disagreements"])
    return 1 if failed else 0


if __name__ == "__main__":
    raise SystemExit(main())
