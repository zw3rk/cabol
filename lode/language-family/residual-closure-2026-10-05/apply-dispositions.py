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

Options for mixed multi-lane waves (all off by default; without them the
behaviour above is unchanged):

  --only-recorded-gap  entries whose ledger row is not in state recorded-gap
                       (census rows, posture records) are SKIPPED and listed,
                       never touched. An entry whose disposition differs from
                       the state of a skipped row is listed as a STATE CONFLICT.
  --combine            several files may target one row. The row gets ONE note
                       and ONE revision stamp:
                         <wave> (<date>): <disp> — [LANE1] <note1> | provenance:
                         <prov1> || [LANE2] <note2> | provenance: <prov2> ...
                       lanes in command-line order, each part tagged with its
                       lane slug. All lanes for a row must agree on the
                       disposition (else exit 2). A repeated identical apply
                       is a no-op (the stamp is not appended twice).
  --keep-old UNIT_ID:LANGUAGE  (repeatable, needs --combine) for the named
                       row the previous ledger note stays verbatim as the
                       first part, tagged [prior], before the lane parts.
                       Naming a row the invocation does not change is exit 2.
                       Re-applying does not nest [prior] in [prior].
  --dry-run            validate, print the full plan, write nothing.
  --ledger / --lanes-dir  override the default paths (used by the unit tests).
"""
import argparse
from collections import Counter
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
    ap.add_argument("--only-recorded-gap", action="store_true",
                    help="skip (and list) entries whose ledger row is not recorded-gap")
    ap.add_argument("--combine", action="store_true",
                    help="allow several lane files to target one row; merge their notes")
    ap.add_argument("--keep-old", action="append", default=[], metavar="UNIT_ID:LANGUAGE",
                    help="with --combine: keep the row's previous note as a [prior] part")
    ap.add_argument("--dry-run", action="store_true",
                    help="validate and print the plan; write nothing")
    ap.add_argument("--ledger", default=None, help="ledger path (default: the corpus ledger)")
    ap.add_argument("--lanes-dir", default=None, help="lanes dir for bare file names")
    args = ap.parse_args()
    if args.keep_old and not args.combine:
        print("ERROR: --keep-old requires --combine", file=sys.stderr)
        return 2
    ledger_path = Path(args.ledger) if args.ledger else LEDGER
    lanes_dir = Path(args.lanes_dir) if args.lanes_dir else LANES

    import datetime
    stamp = args.date or datetime.date.today().isoformat()

    def norm(path: str) -> str:
        # lane dispositions may spell artifacts repo-relative OR with the
        # absolute controller prefix (pre-normalization ledger spellings);
        # compare on the repo-relative form either way
        return path[len(str(ROOT)) + 1:] if path.startswith(str(ROOT) + "/") else path

    rows = [json.loads(l) for l in ledger_path.read_text().splitlines() if l.strip()]
    by_artifact = {norm(r["artifact"]): r for r in rows}
    if len(by_artifact) != len(rows):
        print("ERROR: ledger carries duplicate artifact keys after normalization",
              file=sys.stderr)
        return 2
    residual = {a for a, r in by_artifact.items()
                if "honest residual" in r.get("note", "") or r.get("state") == "recorded-gap"}
    print(f"NOTE: {len(residual)} flippable rows (recorded-gap state or "
          f"honest-residual marker)", file=sys.stderr)

    flips = {}      # artifact -> [(lane slug, entry)] in command-line order
    skipped = []    # (slug, entry, ledger row) under --only-recorded-gap
    seen_files = set()
    for name in args.dispositions:
        p = Path(name)
        if not p.is_absolute():
            p = lanes_dir / name
        if not p.exists():
            print(f"ERROR: {p} not found", file=sys.stderr)
            return 2
        if str(p.resolve()) in seen_files:
            print(f"ERROR: {p} given twice", file=sys.stderr)
            return 2
        seen_files.add(str(p.resolve()))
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
            row_state = by_artifact[art].get("state")
            if args.only_recorded_gap and row_state != "recorded-gap":
                skipped.append((slug, e, by_artifact[art]))
                continue
            if art not in residual:
                print(f"ERROR: {p}: {art} is not a flippable row "
                      "(recorded-gap state required)", file=sys.stderr)
                return 2
            if art in flips and not args.combine:
                print(f"ERROR: duplicate disposition for {art}", file=sys.stderr)
                return 2
            if any(s2 == slug for s2, _ in flips.get(art, [])):
                print(f"ERROR: lane {slug} targets {art} twice", file=sys.stderr)
                return 2
            flips.setdefault(art, []).append((slug, e))

    # --combine: every lane entry for one row must agree on the disposition
    for art, parts in flips.items():
        if len({e["disposition"] for _, e in parts}) > 1:
            print(f"ERROR: lanes disagree on the disposition of {art}: "
                  + ", ".join(f"{s2}={e['disposition']}" for s2, e in parts),
                  file=sys.stderr)
            return 2

    def disp_of(parts):
        return parts[0][1]["disposition"]

    print(f"valid dispositions: {len(flips)} "
          f"(accepted {sum(1 for p_ in flips.values() if disp_of(p_) == 'accepted')}, "
          f"recorded-gap {sum(1 for p_ in flips.values() if disp_of(p_) == 'recorded-gap')})")

    if args.only_recorded_gap:
        print(f"skipped (ledger row not recorded-gap): {len(skipped)}")
        per = Counter((sl, r["state"], r["language"]) for sl, _, r in skipped)
        for (sl, st, lg), n in sorted(per.items()):
            print(f"  skip-count {sl} state={st} lang={lg}: {n}")
        for sl, e, r in skipped:
            print(f"  skip {sl} {e['unit_id']} {r['language']} "
                  f"(ledger {r['state']}, entry {e['disposition']})")
        conflicts = [(sl, e, r) for sl, e, r in skipped if e["disposition"] != r["state"]]
        print(f"STATE CONFLICTS (entry disposition != ledger state; never applied): "
              f"{len(conflicts)}")
        for sl, e, r in conflicts:
            print(f"  conflict {sl} {e['unit_id']} {r['language']}: "
                  f"entry {e['disposition']!r}, ledger {r['state']!r}")

    if args.verify:
        bad = []
        for art, parts in flips.items():
            if disp_of(parts) != "accepted":
                continue
            lang = by_artifact[art]["language"]
            ec = route_exit(ROOT / art, lang)
            mark = "ok" if ec == 0 else f"EXIT {ec}"
            print(f"  verify {'+'.join(s2 for s2, _ in parts)} {parts[0][1]['unit_id']}: {mark}")
            if ec != 0:
                bad.append((parts[0][1]["unit_id"], ec))
        if bad:
            print(f"GATE-FAIL: {len(bad)} accepted rows do not pass their route",
                  file=sys.stderr)
            return 3

    keep = set()
    for spec in args.keep_old:
        unit, sep, lang = spec.rpartition(":")
        keep.add((unit, lang))
        changed = {(by_artifact[a_]["unit_id"], by_artifact[a_]["language"]) for a_ in flips}
        if not sep or (unit, lang) not in changed:
            print(f"ERROR: --keep-old {spec!r} names no row changed by this invocation",
                  file=sys.stderr)
            return 2

    new_rev = f"{args.wave.lower().replace('r4p2','r4-p2-')} ({stamp})"
    plan = []
    for art, parts in flips.items():
        r = by_artifact[art]
        disp = disp_of(parts)
        old_note = r.get("note", "")
        if args.combine:
            body = " || ".join(f"[{sl}] {e['note']} | provenance: {e['provenance']}"
                               for sl, e in parts)
        else:
            body = f"{parts[0][1]['note']} | provenance: {parts[0][1]['provenance']}"
        header = f"{args.wave} ({stamp}): {disp} — "
        if (r["unit_id"], r["language"]) in keep:
            prior_tag = header + "[prior] "
            suffix = " || " + body
            if old_note.startswith(prior_tag) and old_note.endswith(suffix):
                # repeated apply: recover the original prior text, do not nest
                old_note_kept = old_note[len(prior_tag):len(old_note) - len(suffix)]
            else:
                old_note_kept = old_note
            body = f"[prior] {old_note_kept}{suffix}"
        new_note = header + body
        plan.append((art, r, parts, old_note, new_note))

    if args.dry_run:
        print(f"DRY RUN: {len(plan)} rows would change; nothing written")
        for art, r, parts, old_note, new_note in plan:
            print(f"--- {r['unit_id']} {r['language']} lanes={'+'.join(s2 for s2, _ in parts)}")
            print(f"state: {r['state']} -> {disp_of(parts)}")
            print(f"OLD: {old_note}")
            print(f"NEW: {new_note}")
        return 0

    for art, r, parts, old_note, new_note in plan:
        disp = disp_of(parts)
        r["state"] = disp
        r["note"] = new_note
        prev = r.get("revision", "")
        if args.combine and prev.endswith(new_rev):
            pass  # repeated identical apply: do not stack the stamp
        else:
            r["revision"] = f"{prev} {new_rev}".strip()
        r["date"] = stamp
        if disp == "accepted":
            r["parse_state"] = "parsed-clean"
            r["parse_exit"] = 0

    mode = ledger_path.stat().st_mode & 0o777
    tmp = tempfile.NamedTemporaryFile("w", dir=ledger_path.parent, delete=False)
    try:
        for r in rows:
            tmp.write(json.dumps(r) + "\n")  # default ensure_ascii matches the ledger writer
        tmp.close()
        os.chmod(tmp.name, mode)
        # os.replace(src, dst): move the tmp ONTO the ledger path. (Do NOT
        # write LEDGER.replace(tmp.name) — Path.replace renames the LEDGER
        # to tmp's path, the reverse direction.)
        os.replace(tmp.name, ledger_path)
    except BaseException:
        if not tmp.closed:
            tmp.close()
        if pathlib_exists(tmp.name):
            os.unlink(tmp.name)
        raise

    print("ledger states now:", dict(Counter(r["state"] for r in rows)))
    print("commit this flip with a per-lane reasoned message (goal §0.7)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
