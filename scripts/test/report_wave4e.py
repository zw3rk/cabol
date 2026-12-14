#!/usr/bin/env python3
"""Compare complete CABOL-family benchmark runs with the saved V3 reference."""

import argparse
import json
import sys
from pathlib import Path

SCRIPTS = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(SCRIPTS))
sys.path.insert(0, str(SCRIPTS.parent / "comparison/v3-bench"))
from gen_benchmark_dashboard import summarize_cells
from vectors import WORKLOADS

LANGS = ("adabasic", "cabol", "cardalog", "karda", "pascard")
REFERENCE_LANGS = ("pebble", "moist")
EXTERNAL_LANGS = ("aiken", "moist", "opshin", "pebble", "plinth", "plutarch", "scalus")
LEVELS = ("O1", "O3")
COMPARISON_DIR = Path(__file__).resolve().parents[2] / "comparison/v3-bench/results/wave4e"
COMPARISON_FILES = ("after-o1.json", "after-o3.json", "external.json")
UNCHECKED_FILE = "after-o3-unchecked.json"
UNCHECKED_LABEL = "after O3-unchecked"

EXPECTED = {wl: {v.name: "accept" if v.accept else "reject" for v in vectors()}
            for wl, vectors in WORKLOADS.items()}
EXPECTED_SCENARIOS = {wl: list(rows) for wl, rows in EXPECTED.items()}
EXPECTED_TOTALS = {wl: len(names) for wl, names in EXPECTED_SCENARIOS.items()}
EXPECTED_DENOMINATOR = 62
METRICS = (
    ("flat_bytes", "Flat (B)"),
    ("first_cpu", "First CPU"),
    ("first_mem", "First mem"),
    ("fee_lovelace", "Fee (lovelace)"),
)


class ReportError(Exception):
    pass


def load_cells(path: Path, label: str, evaluator: set[str]) -> list:
    if not path.is_file():
        raise ReportError(f"{label}: file not found: {path}")
    try:
        data = json.loads(path.read_text(encoding="utf-8"))
    except (OSError, ValueError) as exc:
        raise ReportError(f"{label}: cannot read JSON from {path.name}: {exc}") from exc
    if not isinstance(data, dict) or not isinstance(data.get("env"), dict):
        raise ReportError(f"{label}: missing benchmark environment")
    sha = data["env"].get("pluc_sha256")
    if not isinstance(sha, str) or len(sha) != 64 or not data["env"].get("pluc_pinned_store"):
        raise ReportError(f"{label}: missing pinned pluc identity")
    evaluator.add(sha)
    if len(evaluator) != 1:
        raise ReportError(f"{label}: pluc differs across runs")
    if label == "external":
        level = data.get("env", {}).get("opt_level")
        if level in (1, 3):
            raise ReportError(f"{label}: wrong optimization level {level}")
    elif label == UNCHECKED_LABEL:
        level = data.get("env", {}).get("opt_level")
        if level != 3 or data.get("env", {}).get("check_mode") != "unchecked":
            raise ReportError(
                f"{label}: wrong optimization level {level} or missing "
                f"check_mode=unchecked {data.get('env', {}).get('check_mode')!r}")
    elif label != "reference":
        level = data.get("env", {}).get("opt_level")
        if data.get("env", {}).get("check_mode") == "unchecked":
            raise ReportError(f"{label}: unexpected check_mode=unchecked")
        if level not in (1, 3) or not label.endswith(f"O{level}"):
            raise ReportError(f"{label}: wrong or missing optimization level {level}")
    cells = data.get("cells") if isinstance(data, dict) else None
    if not isinstance(cells, list) or not cells:
        raise ReportError(f"{label}: {path.name}: top level cells list is missing or empty")
    return cells


def is_positive_int(value) -> bool:
    return isinstance(value, int) and not isinstance(value, bool) and value > 0


def validate_cells(cells: list, label: str, langs) -> None:
    wanted = {(wl, lang) for wl in WORKLOADS for lang in langs}
    seen = {}
    for cell in cells:
        if not isinstance(cell, dict):
            raise ReportError(f"{label}: cell is not an object")
        wl = cell.get("workload")
        lang = cell.get("lang")
        if (wl, lang) not in wanted:
            continue
        key = (wl, lang)
        if key in seen:
            raise ReportError(f"{label}: duplicate cell for {wl} {lang}")
        seen[key] = cell
    missing = sorted(wanted - set(seen))
    if missing:
        detail = ", ".join(f"{wl} {lang}" for wl, lang in missing)
        raise ReportError(f"{label}: missing cells: {detail}")
    if label not in ("reference",):
        extra = sorted({(c.get("workload"), c.get("lang")) for c in cells if isinstance(c, dict)} - wanted)
        if extra:
            detail = ", ".join(f"{wl} {lang}" for wl, lang in extra)
            raise ReportError(f"{label}: unexpected cells: {detail}")
    for (wl, lang), cell in sorted(seen.items()):
        where = f"{label}: {wl} {lang}"
        if cell.get("status") != "ok":
            raise ReportError(f"{where}: status is {cell.get('status')!r} and not ok")
        if label == UNCHECKED_LABEL:
            cmd = cell.get("compile_command")
            if cell.get("check_mode") != "unchecked" or not isinstance(cmd, list) \
                    or not any(isinstance(a, str) and a.startswith("--unchecked=")
                               for a in cmd):
                raise ReportError(f"{where}: missing --unchecked compile_command")
        elif label in ("after O1", "after O3", "before O1", "before O3"):
            cmd = cell.get("compile_command")
            if isinstance(cmd, list) and any(
                    isinstance(a, str) and a.startswith("--unchecked=") for a in cmd):
                raise ReportError(f"{where}: unexpected --unchecked in checked compile_command")
        for field in ("flat_bytes", "witness_bytes"):
            if not is_positive_int(cell.get(field)):
                raise ReportError(f"{where}: missing or invalid {field}")
        results = cell.get("results")
        if not isinstance(results, list):
            raise ReportError(f"{where}: results list is missing")
        names = [r.get("name") if isinstance(r, dict) else None for r in results]
        if len(names) != len(set(names)):
            raise ReportError(f"{where}: duplicate scenario names")
        if names != EXPECTED_SCENARIOS[wl]:
            raise ReportError(
                f"{where}: scenario names do not match the expected "
                f"{EXPECTED_TOTALS[wl]} names for {wl}"
            )
        if len(results) != EXPECTED_TOTALS[wl]:
            raise ReportError(
                f"{where}: denominator is {len(results)} and expected {EXPECTED_TOTALS[wl]}"
            )
        for row in results:
            if not isinstance(row, dict):
                raise ReportError(f"{where}: result row is not an object")
            name = row.get("name")
            expected = row.get("expected")
            verdict = row.get("verdict")
            if expected != EXPECTED[wl][name]:
                raise ReportError(f"{where}: {name}: unexpected expected verdict {expected!r}")
            if verdict not in ("accept", "reject"):
                raise ReportError(f"{where}: {name}: unexpected verdict {verdict!r}")
            if verdict != expected or row.get("ok") is not True:
                raise ReportError(f"{where}: {name}: verdict {verdict!r} does not match expected {expected!r}")
            if expected == "accept":
                if not is_positive_int(row.get("cpu")) or not is_positive_int(row.get("memory")):
                    raise ReportError(f"{where}: {name}: missing CPU or memory metric")
    for lang in langs:
        total = sum(EXPECTED_TOTALS[wl] for wl in WORKLOADS)
        if total != EXPECTED_DENOMINATOR:
            raise ReportError(f"{label}: {lang}: denominator is {total} and expected {EXPECTED_DENOMINATOR}")


def summarize(path: Path, label: str, langs, evaluator: set[str]):
    cells = load_cells(path, label, evaluator)
    validate_cells(cells, label, langs)
    selected = [c for c in cells if (c.get("workload"), c.get("lang")) in {(wl, lang) for wl in WORKLOADS for lang in langs}]
    try:
        summary = summarize_cells(selected)
    except Exception as exc:
        raise ReportError(f"{label}: summarize_cells failed: {exc}") from exc
    for wl in WORKLOADS:
        for lang in langs:
            row = summary.get(wl, {}).get(lang)
            if row is None:
                raise ReportError(f"{label}: {wl} {lang}: missing summary row")
            first = EXPECTED_SCENARIOS[wl][0]
            if row.get("matched") != EXPECTED_TOTALS[wl] or row.get("total") != EXPECTED_TOTALS[wl]:
                raise ReportError(
                    f"{label}: {wl} {lang}: matched/total is "
                    f"{row.get('matched')}/{row.get('total')} and expected {EXPECTED_TOTALS[wl]}/{EXPECTED_TOTALS[wl]}"
                )
            if row.get("first_scenario") != first:
                raise ReportError(f"{label}: {wl} {lang}: first scenario is {row.get('first_scenario')!r} and expected {first!r}")
            for field, _title in METRICS:
                if not is_positive_int(row.get(field)):
                    raise ReportError(f"{label}: {wl} {lang}: missing metric {field}")
            if not is_positive_int(row.get("witness_bytes")):
                raise ReportError(f"{label}: {wl} {lang}: missing metric witness_bytes")
    for lang in langs:
        denominator = sum(summary[wl][lang]["total"] for wl in WORKLOADS)
        if denominator != EXPECTED_DENOMINATOR:
            raise ReportError(f"{label}: {lang}: denominator is {denominator} and expected {EXPECTED_DENOMINATOR}")
    return summary


def fmt(value) -> str:
    return f"{value:,}"


def delta(before: int, after: int) -> str:
    pct = (after - before) * 100.0 / before
    sign = "+" if pct > 0 else ""
    return f"{sign}{pct:.1f}%"


def change(before: int, after: int) -> str:
    return f"{fmt(before)} -> {fmt(after)} ({delta(before, after)})"


def best_reference(reference, wl: str, field: str) -> int:
    return min(reference[wl][lang][field] for lang in REFERENCE_LANGS)


def render(before, after, reference, sources, unchecked=None) -> str:
    lines = []
    lines.append("# Wave 4e Cardano IR benchmark report")
    lines.append("")
    lines.append(
        "CPU and memory are the first accepted scenario for each workload and language. "
        "The fee score in lovelace is `round(44 × witness bytes + 0.0000721 × CPU + 0.0577 × memory)`. "
        "Both family builds, Pebble and Moist were evaluated on the same canonical TxOut vectors. The two external rows are shared across levels."
    )
    lines.append("")
    lines.append(
        "The inputs are " + ", ".join(sources) + ". "
        f"Each language covers {EXPECTED_DENOMINATOR} scenarios per level "
        f"across {len(WORKLOADS)} workloads."
    )
    lines.append("")
    for level in LEVELS:
        lines.append(f"## {level} before and after")
        lines.append("")
        for wl in WORKLOADS:
            lines.append(f"### {wl} ({EXPECTED_TOTALS[wl]} scenarios)")
            lines.append("")
            lines.append("| Language | Match | Flat (B) | First CPU | First mem | Fee (lovelace) |")
            lines.append("|---|---|---|---|---|---|")
            for lang in LANGS:
                brow = before[level][wl][lang]
                arow = after[level][wl][lang]
                lines.append(
                    f"| {lang} | {arow['matched']}/{arow['total']} | "
                    f"{change(brow['flat_bytes'], arow['flat_bytes'])} | "
                    f"{change(brow['first_cpu'], arow['first_cpu'])} | "
                    f"{change(brow['first_mem'], arow['first_mem'])} | "
                    f"{change(brow['fee_lovelace'], arow['fee_lovelace'])} |"
                )
            lines.append("")
    if unchecked is not None:
        lines.append("## O3 checked vs O3 --unchecked")
        lines.append("")
        lines.append(
            "The CABOL family compiled with the full nine-class `--unchecked` list "
            "(`ledger-context,fault-guards,purpose,payload-shape,purpose-tag,"
            "scriptinfo-payload,txinfo-arity,txoutref-walk,field-kinds`) against the "
            "checked O3 build. External compilers are unchanged."
        )
        lines.append("")
        for wl in WORKLOADS:
            lines.append(f"### {wl} ({EXPECTED_TOTALS[wl]} scenarios)")
            lines.append("")
            lines.append("| Language | Match | Flat (B) | First CPU | First mem | Fee (lovelace) |")
            lines.append("|---|---|---|---|---|---|")
            for lang in LANGS:
                crow = after["O3"][wl][lang]
                urow = unchecked[wl][lang]
                lines.append(
                    f"| {lang} | {urow['matched']}/{urow['total']} | "
                    f"{change(crow['flat_bytes'], urow['flat_bytes'])} | "
                    f"{change(crow['first_cpu'], urow['first_cpu'])} | "
                    f"{change(crow['first_mem'], urow['first_mem'])} | "
                    f"{change(crow['fee_lovelace'], urow['fee_lovelace'])} |"
                )
            lines.append("")
    lines.append("## Reference Pebble and Moist (recorded)")
    lines.append("")
    for wl in WORKLOADS:
        lines.append(f"### {wl} (recorded)")
        lines.append("")
        lines.append("| Source | Match | Flat (B) | First CPU | First mem | Fee (lovelace) | First scenario |")
        lines.append("|---|---|---|---|---|---|---|")
        for lang in REFERENCE_LANGS:
            row = reference[wl][lang]
            lines.append(
                f"| {lang} (recorded) | {row['matched']}/{row['total']} | "
                f"{fmt(row['flat_bytes'])} | {fmt(row['first_cpu'])} | "
                f"{fmt(row['first_mem'])} | {fmt(row['fee_lovelace'])} | {row['first_scenario']} |"
            )
        lines.append("")
    lines.append("## Matches or improvements against both references")
    lines.append("")
    lines.append(
        "Each count includes results at or below the lower of Pebble and Moist for the same workload and metric. "
        "Counts use the four workloads as the denominator."
    )
    lines.append("")
    lines.append("| Level | Language | Flat | CPU | Mem | Fee |")
    lines.append("|---|---|---|---|---|---|")
    for level in LEVELS:
        for lang in LANGS:
            counts = []
            for field, _title in METRICS:
                wins = sum(
                    1 for wl in WORKLOADS
                    if after[level][wl][lang][field] <= best_reference(reference, wl, field)
                )
                counts.append(f"{wins}/4")
            lines.append(f"| {level} after | {lang} | {' | '.join(counts)} |")
    if unchecked is not None:
        for lang in LANGS:
            counts = []
            for field, _title in METRICS:
                wins = sum(
                    1 for wl in WORKLOADS
                    if unchecked[wl][lang][field] <= best_reference(reference, wl, field)
                )
                counts.append(f"{wins}/4")
            lines.append(f"| O3 --unchecked | {lang} | {' | '.join(counts)} |")
    lines.append("")
    return "\n".join(lines)


def render_comparison(after, external, sources, unchecked=None) -> str:
    lines = [
        "# Plutus V3 benchmark across all 12 compilers",
        "",
        "Each contract ranks the five family compilers at O1, O3 (checked) and "
        "O3 --unchecked alongside seven external builds. Lower fees rank first, "
        "with ties sorted by Flat size, CPU, memory and compiler name. All rows "
        "use the same vectors and pinned evaluator.",
        "",
        "CPU and memory are execution units for the first accepting scenario. Fee is "
        "the benchmark score in lovelace, including the script witness. "
        "See [the benchmark rules](../../README.md#rules-of-the-benchmark) and "
        "[the separate validation probes](../../README.md#validation-outside-the-scored-vectors).",
        "",
        "## Fee scores in lovelace",
        "",
        "Each compiler matched all 62 verdicts. This overview uses O3 for the family, "
        "with the five `--unchecked` family rows below their checked counterparts. "
        "Bold marks the lowest score for each workload.",
        "",
        "| Compiler | " + " | ".join(w.title() for w in WORKLOADS) + " |",
        "|---|" + "---:|" * len(WORKLOADS),
    ]
    fees = {w: {lang: row["fee_lovelace"] for lang, row in
                (after["O3"][w] | external[w]).items()} for w in WORKLOADS}
    if unchecked is not None:
        for w in WORKLOADS:
            for lang, row in unchecked[w].items():
                fees[w][f"{lang} (--unchecked)"] = row["fee_lovelace"]
    names = {"cabol": "CABOL", "pascard": "PasCard", "adabasic": "AdaBasic",
             "cardalog": "CardaLog", "opshin": "OpShin"}
    overview_langs = sorted(
        list(LANGS + EXTERNAL_LANGS)
        + ([f"{lang} (--unchecked)" for lang in LANGS] if unchecked is not None else []),
        key=lambda l: (l.removesuffix(" (--unchecked)"), l.endswith("(--unchecked)")))
    for lang in overview_langs:
        base = lang.removesuffix(" (--unchecked)")
        cells = [names.get(base, base.title()) + (" (--unchecked)" if lang != base else "")]
        for scores in fees.values():
            cell = fmt(scores[lang])
            cells.append(f"**{cell}**" if scores[lang] == min(scores.values()) else cell)
        lines.append("| " + " | ".join(cells) + " |")
    lines.extend(["", "## Rankings by contract", "",
                  "Inputs include " + ", ".join(sources) + ".", ""])
    lines.append("| Contract | Rank | Level | Compiler | Matched/total | Flat (B) | CPU | Memory | Fee (lovelace) |")
    lines.append("|---|---|---|---|---|---|---|---|---|")
    for wl in WORKLOADS:
        rows = [(level, lang, after[level][wl][lang]) for level in LEVELS for lang in LANGS]
        if unchecked is not None:
            rows.extend(("O3-unchecked", lang, unchecked[wl][lang]) for lang in LANGS)
        rows.extend(("external", lang, external[wl][lang]) for lang in EXTERNAL_LANGS)
        rows.sort(key=lambda item: (
            item[2]["fee_lovelace"], item[2]["flat_bytes"], item[2]["first_cpu"],
            item[2]["first_mem"], item[1], item[0]))
        for rank, (level, lang, row) in enumerate(rows, start=1):
            lines.append(
                f"| {wl} | {rank} | {level} | {lang} | {row['matched']}/{row['total']} | "
                f"{fmt(row['flat_bytes'])} | {fmt(row['first_cpu'])} | "
                f"{fmt(row['first_mem'])} | {fmt(row['fee_lovelace'])} |"
            )
    lines.append("")
    return "\n".join(lines)


def main(argv=None) -> int:
    parser = argparse.ArgumentParser(description="Compare the Cardano IR baseline with the latest benchmark")
    parser.add_argument("--before-o1", type=Path)
    parser.add_argument("--before-o3", type=Path)
    parser.add_argument("--after-o1", type=Path)
    parser.add_argument("--after-o3", type=Path)
    parser.add_argument("--after-o3-unchecked", type=Path,
                        help="O3 --unchecked family results (after-o3-unchecked.json); "
                             "in standalone mode the saved wave4e file is used when present")
    parser.add_argument("--reference", type=Path)
    parser.add_argument("--out", type=Path)
    parser.add_argument("--comparison-out", type=Path,
                        help="also write the all-compiler comparison table; "
                             "with no other arguments it reads the saved wave4e JSON files")
    args = parser.parse_args(argv)
    inputs = (args.before_o1, args.before_o3, args.after_o1, args.after_o3, args.reference)
    standalone = args.comparison_out and not args.out and not any(inputs)
    if standalone:
        args.after_o1, args.after_o3, args.reference = (
            COMPARISON_DIR / name for name in COMPARISON_FILES)
        if args.after_o3_unchecked is None and (COMPARISON_DIR / UNCHECKED_FILE).is_file():
            args.after_o3_unchecked = COMPARISON_DIR / UNCHECKED_FILE
    elif not args.out or not all(inputs):
        parser.error("provide --comparison-out alone or all five inputs and --out")
    if args.comparison_out and args.out and args.out.resolve() == args.comparison_out.resolve():
        parser.error("the report and comparison need different output files")
    try:
        evaluator = set()
        after = {
            "O1": summarize(args.after_o1, "after O1", LANGS, evaluator),
            "O3": summarize(args.after_o3, "after O3", LANGS, evaluator),
        }
        unchecked = None
        if args.after_o3_unchecked is not None:
            unchecked = summarize(args.after_o3_unchecked, UNCHECKED_LABEL, LANGS, evaluator)
        sources = [
            f"after O1 {args.after_o1.name}",
            f"after O3 {args.after_o3.name}",
            f"reference {args.reference.name}",
        ]
        if unchecked is not None:
            sources.append(f"after O3-unchecked {args.after_o3_unchecked.name}")
        outputs = {}
        if args.comparison_out:
            external = summarize(args.reference, "external", EXTERNAL_LANGS, evaluator)
            revision = json.loads(args.after_o3.read_text(encoding="utf-8"))["env"].get("compiler_revision")
            if revision:
                sources.append(f"O3 compiler {revision[:9]}")
            env = json.loads(args.reference.read_text(encoding="utf-8"))["env"]
            if env.get("refresh"):
                sources.append(f"Aiken {env['aiken'].split('+')[0].removeprefix('aiken v')} and Pebble "
                               f"{env['pebble'].splitlines()[0].split()[-1]} "
                               f"refreshed from {env['refresh']['base_git_head'][:9]}")
            outputs[args.comparison_out] = render_comparison(after, external, sources, unchecked)
        if args.out:
            before = {
                "O1": summarize(args.before_o1, "before O1", LANGS, evaluator),
                "O3": summarize(args.before_o3, "before O3", LANGS, evaluator),
            }
            reference = summarize(args.reference, "reference", REFERENCE_LANGS, evaluator)
            sources = [f"before O1 {args.before_o1.name}", f"before O3 {args.before_o3.name}"] + sources
            outputs[args.out] = render(before, after, reference, sources, unchecked)
        for path, text in outputs.items():
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text(text, encoding="utf-8")
    except ReportError as exc:
        print(f"error: {exc}", file=sys.stderr)
        return 2
    except OSError as exc:
        print(f"error: {exc}", file=sys.stderr)
        return 2
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
