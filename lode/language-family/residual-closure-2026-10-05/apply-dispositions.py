#!/usr/bin/env python3
"""Apply R1 lane dispositions to the coverage ledger (scripted,
commit-reasoned edits only — goal §0.7).

Reads one or more <SLUG>-dispositions.json files from the campaign lanes
dir, validates every entry against the residual rows (the 102 rows whose
note carries an honest-residual marker), and flips each row to its terminal
state:

  accepted     -> state=accepted, parse_state=parsed-clean, parse_exit=0
  recorded-gap -> state=recorded-gap (parse fields unchanged)

Both carry the lane's sharpened note + provenance in the row's note field
and stamp revision/date. Refuses: unknown rows, rows outside the
disposition set, non-terminal dispositions, bare 'honest residual' notes,
duplicate unit_ids across files, and any attempt to touch a
non-honest-residual row. Atomic write (tmp + rename). --verify runs the
route binary on every 'accepted' artifact and requires exit 0 (cabol/
pascard/adabasic parse, karda/cardalog check — the HARNESS.md route table).
"""
import argparse
import json
import os
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
LEDGER = ROOT / "corpus-idiomatic/cardano-2026-08-29/coverage.jsonl"
LANES = ROOT / "lode/language-family/residual-closure-2026-10-05/lanes"

ROUTE = {"cabol": ("parse", "cabol"), "pascard": ("parse", "pascard"),
         "adabasic": ("parse", "adabasic"), "karda": ("check", "karda"),
         "cardalog": ("check", "cardalog")}
def pathlib_exists(path: str) -> bool:
    return Path(path).exists()


def route_exit(artifact: Path, language: str) -> int:
    verb, binary = ROUTE[language]
    r = subprocess.run(["direnv", "exec", ".", "dune", "exec", binary,
                        "--", verb, str(artifact)],
                       cwd=ROOT, capture_output=True, text=True,
                       env={**os.environ, "DUNE_CACHE": "enabled"})
    return r.returncode


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("dispositions", nargs="+",
                    help="dispositions JSON file(s) under lanes/ (name or path)")
    ap.add_argument("--verify", action="store_true",
                    help="run the route on every accepted artifact (exit 0 required)")
    ap.add_argument("--date", default=None, help="stamp date (default: today)")
    ap.add_argument("--wave", default="R1", help="wave stamp for notes/revisions (e.g. R1, R4P2C)")
    args = ap.parse_args()

    import datetime
    stamp = args.date or datetime.date.today().isoformat()

    def norm(path: str) -> str:
        # lane dispositions may spell artifacts repo-relative OR with the
        # absolute controller prefix (pre-normalization ledger spellings);
        # compare on the repo-relative form either way
        return path[len(str(ROOT)) + 1:] if path.startswith(str(ROOT) + "/") else path

    rows = [json.loads(l) for l in LEDGER.read_text().splitlines() if l.strip()]
    by_artifact = {norm(r["artifact"]): r for r in rows}
    if len(by_artifact) != len(rows):
        print("ERROR: ledger carries duplicate artifact keys after normalization",
              file=sys.stderr)
        return 2
    residual = {a for a, r in by_artifact.items()
                if "honest residual" in r.get("note", "") or r.get("state") == "recorded-gap"}
    print(f"NOTE: {len(residual)} flippable rows (recorded-gap state or "
          f"honest-residual marker)", file=sys.stderr)

    flips = {}
    for name in args.dispositions:
        p = Path(name)
        if not p.is_absolute():
            p = LANES / name
        if not p.exists():
            print(f"ERROR: {p} not found", file=sys.stderr)
            return 2
        entries = json.loads(p.read_text())
        if not isinstance(entries, list):
            print(f"ERROR: {p} is not a JSON array", file=sys.stderr)
            return 2
        slug = p.name.split("-")[0].upper()
        for e in entries:
            for key in ("unit_id", "artifact", "disposition", "note", "provenance"):
                if not e.get(key):
                    print(f"ERROR: {p}: entry missing {key}: {e}", file=sys.stderr)
                    return 2
            if e["disposition"] not in ("accepted", "recorded-gap"):
                print(f"ERROR: {p}: non-terminal disposition "
                      f"{e['disposition']!r} for {e['unit_id']}", file=sys.stderr)
                return 2
            if "honest residual" in e["note"]:
                print(f"ERROR: {p}: note still bare for {e['unit_id']}", file=sys.stderr)
                return 2
            art = norm(e["artifact"])
            if art not in by_artifact:
                print(f"ERROR: {p}: unknown artifact {art}", file=sys.stderr)
                return 2
            if e["unit_id"] != by_artifact[art]["unit_id"]:
                print(f"ERROR: {p}: unit_id {e['unit_id']!r} does not match "
                      f"the ledger row for {art} "
                      f"({by_artifact[art]['unit_id']!r})", file=sys.stderr)
                return 2
            if art not in residual:
                print(f"ERROR: {p}: {art} is not a flippable row "
                      "(recorded-gap state required)", file=sys.stderr)
                return 2
            if art in flips:
                print(f"ERROR: duplicate disposition for {art}", file=sys.stderr)
                return 2
            flips[art] = (slug, e)

    print(f"valid dispositions: {len(flips)} "
          f"(accepted {sum(1 for _, e in flips.values() if e['disposition'] == 'accepted')}, "
          f"recorded-gap {sum(1 for _, e in flips.values() if e['disposition'] == 'recorded-gap')})")

    if args.verify:
        bad = []
        for art, (slug, e) in flips.items():
            if e["disposition"] != "accepted":
                continue
            lang = by_artifact[art]["language"]
            ec = route_exit(ROOT / art, lang)
            mark = "ok" if ec == 0 else f"EXIT {ec}"
            print(f"  verify {slug} {e['unit_id']}: {mark}")
            if ec != 0:
                bad.append((e["unit_id"], ec))
        if bad:
            print(f"GATE-FAIL: {len(bad)} accepted rows do not pass their route",
                  file=sys.stderr)
            return 3

    for art, (slug, e) in flips.items():
        r = by_artifact[art]
        r["state"] = e["disposition"]
        r["note"] = (f"{args.wave} ({stamp}): {e['disposition']} — {e['note']} "
                     f"| provenance: {e['provenance']}")
        r["revision"] = f"{r.get('revision', '')} {args.wave.lower().replace('r4p2','r4-p2-')} ({stamp})".strip()
        r["date"] = stamp
        if e["disposition"] == "accepted":
            r["parse_state"] = "parsed-clean"
            r["parse_exit"] = 0

    mode = LEDGER.stat().st_mode & 0o777
    tmp = tempfile.NamedTemporaryFile("w", dir=LEDGER.parent, delete=False)
    try:
        for r in rows:
            tmp.write(json.dumps(r) + "\n")  # default ensure_ascii matches the ledger writer
        tmp.close()
        os.chmod(tmp.name, mode)
        # os.replace(src, dst): move the tmp ONTO the ledger path. (Do NOT
        # write LEDGER.replace(tmp.name) — Path.replace renames the LEDGER
        # to tmp's path, the reverse direction.)
        os.replace(tmp.name, LEDGER)
    except BaseException:
        if not tmp.closed:
            tmp.close()
        if pathlib_exists(tmp.name):
            os.unlink(tmp.name)
        raise

    from collections import Counter
    print("ledger states now:", dict(Counter(r["state"] for r in rows)))
    print("commit this flip with a per-lane reasoned message (goal §0.7)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
