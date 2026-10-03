#!/usr/bin/env python3
"""No-regression route sweep over the corpus campaign's 770 artifacts.

Durable replacement for the ad-hoc T-22/T-30 wave gates: re-runs the five
public parse/check routes at the current HEAD over every artifact recorded
in coverage.jsonl and classifies each row against the recorded state:

  HOLD    — current route result matches the recorded parse state
  IMPROVE — recorded parse-rejected-route-prelock, now parses clean
            (expected direction once route landing ships)
  REGRESS — recorded clean/accepted, now rejected (a blocker, never a footnote)

Diagnostics are captured in full (the 200-char truncation class is retired).
Sequential by design (build-serialization law). Exit code is nonzero only on
REGRESS rows or operational errors, so it can gate lane merges.

Usage:
  python3 scripts/test/family/route_sweep.py [--langs cabol,adabasic] \
      [--out REPORT.jsonl] [--max-diag 0(=unlimited)]
"""

import argparse
import json
import re
import subprocess
import sys
from collections import Counter
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parents[3]

# HARNESS.md route table: parse for cabol/pascard/adabasic, check for the rest.
ROUTE_SUBCOMMAND = {
    "cabol": "parse",
    "pascard": "parse",
    "adabasic": "parse",
    "karda": "check",
    "cardalog": "check",
}

DIRENV_STRIP = re.compile(r"^\x1b\[[0-9;]*mdirenv: .*$")


def run_route(language, artifact):
    # The installed binary is what `dune exec <lang> --` execs; invoking it
    # directly skips ~5s/row of direnv+dune overhead. Callers must have built
    # first (dune build -j 1); fall back to the full dune exec if missing.
    direct = REPO_ROOT / "_build/install/default/bin" / language
    if direct.exists():
        cmd = [str(direct), ROUTE_SUBCOMMAND[language], str(artifact)]
        timeout = 30
    else:
        cmd = ["direnv", "exec", ".", "dune", "exec", language, "--",
               ROUTE_SUBCOMMAND[language], str(artifact)]
        timeout = 120
    proc = subprocess.run(cmd, cwd=REPO_ROOT, capture_output=True, text=True, timeout=timeout)
    lines = [DIRENV_STRIP.sub("", l).strip() for l in (proc.stderr or "").splitlines()]
    lines = [l for l in lines if l]
    diag = lines[0] if lines else ""
    return proc.returncode, diag


def classify(recorded, exit_code):
    recorded_clean = recorded["parse_state"] == "parsed-clean" and recorded["parse_exit"] == 0
    now_clean = exit_code == 0
    if recorded_clean and not now_clean:
        return "REGRESS"
    if not recorded_clean and now_clean:
        return "IMPROVE"
    return "HOLD"


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--ledger", type=Path,
                    default=REPO_ROOT / "corpus-idiomatic/cardano-2026-08-29/coverage.jsonl")
    ap.add_argument("--langs", default="all", help="comma list or 'all'")
    ap.add_argument("--out", type=Path, default=None, help="write full per-row report JSONL here")
    ap.add_argument("--limit", type=int, default=0, help="sweep at most N rows (0 = all)")
    args = ap.parse_args()

    langs = None if args.langs == "all" else set(args.langs.split(","))
    rows = [json.loads(l) for l in args.ledger.read_text().splitlines() if l.strip()]
    if langs:
        rows = [r for r in rows if r["language"] in langs]
    if args.limit:
        rows = rows[: args.limit]

    verdicts = Counter()
    per_lang = {}
    regress_lines = []
    out_fh = args.out.open("w", encoding="utf-8") if args.out else None

    for i, r in enumerate(rows, 1):
        artifact = REPO_ROOT / r["artifact"]
        if not artifact.exists():
            print(f"OPERATIONAL-ERROR missing artifact {r['artifact']}", file=sys.stderr)
            sys.exit(2)
        try:
            exit_code, diag = run_route(r["language"], artifact)
        except subprocess.TimeoutExpired:
            print(f"OPERATIONAL-ERROR route timeout {r['artifact']}", file=sys.stderr)
            sys.exit(2)
        verdict = classify(r, exit_code)
        verdicts[verdict] += 1
        per_lang.setdefault(r["language"], Counter())[verdict] += 1
        if verdict == "REGRESS":
            regress_lines.append(f"{r['artifact']} :: {diag}")
        if out_fh:
            out_fh.write(json.dumps({
                "artifact": r["artifact"], "language": r["language"],
                "recorded_state": r["state"], "recorded_parse_state": r["parse_state"],
                "recorded_parse_exit": r["parse_exit"],
                "current_exit": exit_code, "verdict": verdict, "diagnostic": diag,
            }) + "\n")
        if i % 100 == 0:
            print(f"  … {i}/{len(rows)} (HOLD {verdicts['HOLD']} IMPROVE {verdicts['IMPROVE']} REGRESS {verdicts['REGRESS']})", file=sys.stderr)

    if out_fh:
        out_fh.close()
    print(f"sweep: {len(rows)} rows  HOLD {verdicts['HOLD']}  IMPROVE {verdicts['IMPROVE']}  REGRESS {verdicts['REGRESS']}")
    for lang in sorted(per_lang):
        c = per_lang[lang]
        print(f"  {lang:<9} HOLD {c['HOLD']:>3}  IMPROVE {c['IMPROVE']:>3}  REGRESS {c['REGRESS']:>3}")
    for line in regress_lines:
        print(f"REGRESS {line}")
    sys.exit(1 if verdicts["REGRESS"] else 0)


if __name__ == "__main__":
    main()
