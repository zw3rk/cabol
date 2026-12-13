#!/usr/bin/env python3
"""Measure the sibling corpus at O3 using each battery's deployment parameters.

Run alongside the live record checks, which verify the recorded refusals.
CABOL's separate parity gate handles its SCRIPT-PARAMETERS and runtime oracle.
"""

import argparse
import json
import subprocess
import sys
import tempfile
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import test_cabol_cir_parity as parity

ROOT = parity.REPO
LEDGERS = ROOT / "corpus-idiomatic/cardano-2026-08-29"
LANGUAGES = {
    "pascard": ("pascard", LEDGERS / "pascard-r27-ledger.jsonl"),
    "adabasic": ("abas", LEDGERS / "adabasic-r24-ledger.jsonl"),
    "cardalog": ("clog", ROOT / "test/cardalog/corpus_ledger_r29.jsonl"),
    "karda": ("karda", LEDGERS / "karda-r31-ledger.jsonl"),
}
LIMIT = 16 * 1024


def parameters(lang, record):
    unit = record["unit"]
    if lang in ("pascard", "karda"):
        battery = (LEDGERS / record["battery"]).with_suffix(".json")
        spec = json.loads(battery.read_text())
        paths = [spec.get("params")]
        # Karda also deploys separately for per-row parameter overrides.
        if lang == "karda":
            paths.extend(row.get("params") for row in spec["rows"])
        return sorted({ROOT / path for path in paths if path}) or [None]
    directory = ROOT / "test" / lang / "corpus_batteries"
    sidecar = record.get("sidecar") or {}
    if lang == "cardalog" and sidecar.get("file"):
        return [directory / sidecar["file"]]
    # Includes the different script forms in multi-deployment batteries.
    return sorted(directory.glob(unit + ".*params.json")) or [None]


def measure(exe, lang, source, params, pluc, out):
    flags = [] if params is None else ["--params", params]
    if lang == "karda":
        args = ["-O", "3", *flags, source, "-o", out]
    elif lang == "adabasic":
        args = ["-O", "3", source, *flags, "-o", out]
    else:
        args = [source, "-O", "3", "-o", out, *flags]
    out.unlink(missing_ok=True)
    subprocess.run([exe, "compile", *args], cwd=ROOT, capture_output=True,
                   timeout=600, check=True)
    encoded = subprocess.run([pluc, "--echo", "--output-format", "flat", out],
                             capture_output=True, timeout=120, check=True)
    if not encoded.stdout:
        raise ValueError("empty Flat encoding")
    return len(encoded.stdout)


def check(lang, bin_dir, pluc, work):
    ext, ledger = LANGUAGES[lang]
    records = [json.loads(line) for line in ledger.read_text().splitlines()]
    units = {record["unit"] for record in records}
    if len(units) != len(records) or units != set(parity.B.BATTERIES):
        raise ValueError(f"{ledger} must cover each registered unit exactly once")
    exe = (bin_dir / lang if bin_dir else
           ROOT / "_build/default/src" / lang / f"{lang}_main.exe")
    sizes = []
    skipped = 0
    for record in records:
        if record["class"] == "RECORDED-GAP":
            skipped += 1
            continue
        unit = record["unit"]
        source = parity.CORPUS / unit / f"{unit}.{ext}"
        for params in parameters(lang, record):
            label = f"{lang}/{unit} ({params.name if params else 'default'})"
            try:
                size = measure(exe, lang, source, params, pluc,
                               work / f"{lang}.uplc")
            except subprocess.CalledProcessError as exc:
                raise RuntimeError(f"{label}: {exc.stderr.decode(errors='replace')[-800:]}") from exc
            print(f"{label} {size} bytes", flush=True)
            sizes.append((size, unit))
    largest, name = max(sizes)
    for size, unit in sizes:
        if size >= LIMIT:
            print(f"FAIL {lang}/{unit} {size} bytes >= {LIMIT}", file=sys.stderr)
    print(f"{lang} {len(records)-skipped} units, {len(sizes)} deployments, "
          f"{skipped} recorded gaps, largest {name} at {largest} bytes")
    return largest < LIMIT


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--bin-dir", type=Path)
    parser.add_argument("--lang", choices=LANGUAGES, action="append")
    args = parser.parse_args()
    pluc = parity.resolve_pluc()
    if not pluc:
        parser.error("provide the pinned pluc via CABOL_PLUC")
    with tempfile.TemporaryDirectory() as temp:
        results = [check(lang, args.bin_dir, pluc, Path(temp))
                   for lang in args.lang or LANGUAGES]
    return 0 if all(results) else 1


if __name__ == "__main__":
    raise SystemExit(main())
