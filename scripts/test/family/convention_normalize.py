#!/usr/bin/env python3
"""H-3 convention normalization: census, plan and (guarded) apply (gap-closure 2026-10-03, RC 2026-10-13).

Censuses the reviewer-flagged convention drift classes across the campaign
records (GAP-ANALYSIS-2026-10-02 section 6): lane-id header/coverage
mismatches (zero-padding + form drift: pilot-/wN-/wave-), purpose-token
separator drift (+ vs /), authoring-date vs revise-date header drift, and
catalogue-map.jsonl staleness for the rows dispositions.jsonl supersedes.

Default mode is a dry run: it prints the census and the full plan (every
header rewrite, every ledger digest update, every provenance note, every
catalogue-map change) and writes nothing. It also checks, on temporary copies,
that each rewritten artifact gives the same route result as before (needs the
route binaries; skipped with a note when they are missing).

`--apply --yes` performs, as one scripted change:
  1. the header rewrites: `lane:` zero-padding to the ledger form and the
     `purpose:` separator `+` -> `/` (artifact bytes change in those header
     lines only);
  2. the `artifact_sha256` update in coverage.jsonl for exactly the touched
     artifacts (the new pin is the sha256 of the rewritten bytes; only that
     value changes, untouched rows stay byte-identical; atomic write);
  3. a `## RC H-3 provenance` bullet in each touched unit's VERIFICATION.md;
  4. the three stale catalogue-map.jsonl rows (CC-0165/0181/0237): `wave` is set
     to the dispositions.jsonl value when dispositions carries one; a row
     without a dispositions wave (CC-0237) is reported and left alone.
Safety: the route (parse/check) is run on every touched artifact before and
after the rewrite; any change in exit or diagnostic restores all files and
aborts. A second apply changes nothing.

The date class (header `date:` older than the first `revision` date) is only
censused: no source states a rewrite rule (see the RC H-3 report).

Usage:
  python3 scripts/test/family/convention_normalize.py                 # census + plan
  python3 scripts/test/family/convention_normalize.py --apply --yes
  Options: --root DIR  --bindir DIR  --date YYYY-MM-DD
"""

import argparse
import collections
import datetime
import hashlib
import json
import os
import re
import sys
import tempfile
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import verification_rebaseline as vr  # noqa: E402  (route runner, provenance section writer)

REPO = Path(__file__).resolve().parents[3]
CORPUS = REPO / "examples/corpus-idiomatic/cardano-2026-08-29"
LEDGERS_REL = "corpus-idiomatic/cardano-2026-08-29"
LEDGERS = REPO / LEDGERS_REL
PROV_HEADING = "## RC H-3 provenance"

# Provenance header prefix per language (campaign WORK-ORDER-TEMPLATE §7).
PREFIX = {"cabol": "*", "pascard": "(**", "adabasic": "'", "karda": "/", "cardalog": "%"}
KEY_RE = re.compile(r"^\s*\S{0,3}\s*(unit-id|corpus-row|purpose|date|lane|reviewer)\s*:\s*(.+?)\s*$", re.IGNORECASE)

# catalogue-map rows dispositions.jsonl superseded (GAP §6; verified T-25/T-27).
STALE_CC = {"CC-0165", "CC-0181", "CC-0237"}


def header_fields(lines, lang):
    """Return [(key, value, line_index0, (start, end))] from the provenance header.

    `lines` are line contents without line endings; (start, end) is the span of
    the value inside its line.
    """
    prefix = PREFIX.get(lang, "%")
    out = []
    for i, line in enumerate(lines[:25]):
        if lang == "pascard" and not (line.strip().startswith("(*") or line.strip().startswith("*")):
            # pascard block comment continuation lines carry leading '*'
            if not line.lstrip().startswith("*") and not line.strip().startswith("(*"):
                continue
        elif not line.lstrip().startswith(prefix):
            continue
        m = KEY_RE.match(line)
        if m:
            out.append((m.group(1).lower(), m.group(2), i, m.span(2)))
    return out


def header_keys(path, lang):
    """Return [(key, value, line_no)] from a provenance header (first ~25 lines)."""
    try:
        lines = path.read_text(encoding="utf-8", errors="replace").splitlines()[:25]
    except OSError:
        return []
    return [(k, v, i + 1) for k, v, i, _ in header_fields(lines, lang)]


def lane_forms_match(header_lane, ledger_lane):
    """Do two lane ids agree modulo the recorded convention drift?"""
    h, l = header_lane.strip(), ledger_lane.strip()
    if h == l:
        return True
    hz = re.sub(r"cu-0*(\d+)", lambda m: f"cu-{int(m.group(1)):03d}", h)
    lz = re.sub(r"cu-0*(\d+)", lambda m: f"cu-{int(m.group(1)):03d}", l)
    if hz == lz:
        return True  # zero-padding only
    return False


# ------------------------------------------------------------ rewrites ----

def rewrite_header(text, lang, ledger_lane):
    """Return (new_text, changes) for one artifact.

    changes is a list of (field, old, new): `lane` (zero-padding only, to the
    ledger form) and `purpose` (`+` -> `/`). Only the value span inside the
    header line is replaced; every other byte, line endings included, is kept.
    """
    lines = text.splitlines(keepends=True)
    bare = [l.rstrip("\r\n") for l in lines]
    changes = []
    for key, val, i, (a, b) in header_fields(bare, lang):
        new = None
        if key == "lane" and ledger_lane and val != ledger_lane and lane_forms_match(val, ledger_lane):
            new = ledger_lane
        elif key == "purpose" and "+" in val:
            new = val.replace("+", "/")
        if new is not None:
            lines[i] = bare[i][:a] + new + bare[i][b:] + lines[i][len(bare[i]):]
            changes.append((key, val, new))
    return "".join(lines), changes


def sha256_bytes(b):
    return hashlib.sha256(b).hexdigest()


def update_ledger_text(text, updates):
    """Replace artifact_sha256 for {artifact: (old_sha, new_sha)}; nothing else changes."""
    lines = text.splitlines(keepends=True)
    seen = set()
    for n, line in enumerate(lines):
        if not line.strip():
            continue
        row = json.loads(line)
        if row["artifact"] not in updates:
            continue
        old, new = updates[row["artifact"]]
        if row["artifact_sha256"] != old:
            raise ValueError(f"ledger pin for {row['artifact']} is not the expected digest")
        needle = f'"artifact_sha256": "{old}"'
        if line.count(needle) != 1:
            raise ValueError(f"cannot locate the digest in the ledger line of {row['artifact']}")
        lines[n] = line.replace(needle, f'"artifact_sha256": "{new}"')
        row["artifact_sha256"] = new
        if json.loads(lines[n]) != row:
            raise ValueError(f"ledger line of {row['artifact']} changed beyond the digest")
        seen.add(row["artifact"])
    missing = set(updates) - seen
    if missing:
        raise ValueError(f"no ledger row for {sorted(missing)}")
    return "".join(lines)


def plan_catalogue(map_text, disp_text):
    """Plan the stale catalogue-map rows: [(cc, old_wave, new_wave or None)].

    new_wave is the dispositions.jsonl wave; None when dispositions carries no
    (different) wave, in which case the row is reported and left alone.
    """
    disp = {}
    for l in disp_text.splitlines():
        if l.strip():
            d = json.loads(l)
            disp[str(d.get("contract_id"))] = d
    out = []
    for l in map_text.splitlines():
        if not l.strip():
            continue
        c = json.loads(l)
        cc = str(c.get("contract_id"))
        if cc in STALE_CC:
            dw = disp.get(cc, {}).get("wave")
            out.append((cc, c.get("wave"), dw if dw and dw != c.get("wave") else None))
    return out


def update_catalogue_text(map_text, changes):
    """Apply {cc: (old_wave, new_wave)} to the `wave` value of those rows only."""
    lines = map_text.splitlines(keepends=True)
    done = set()
    for n, line in enumerate(lines):
        if not line.strip():
            continue
        c = json.loads(line)
        cc = str(c.get("contract_id"))
        if cc not in changes:
            continue
        old, new = changes[cc]
        needle = f'"wave": "{old}"'
        if c.get("wave") != old or line.count(needle) != 1:
            raise ValueError(f"cannot locate wave of {cc} in catalogue-map.jsonl")
        lines[n] = line.replace(needle, f'"wave": "{new}"')
        c["wave"] = new
        if json.loads(lines[n]) != c:
            raise ValueError(f"catalogue-map row {cc} changed beyond wave")
        done.add(cc)
    if done != set(changes):
        raise ValueError(f"catalogue-map rows missing: {sorted(set(changes) - done)}")
    return "".join(lines)


def provenance_bullet(date, entries):
    """One dated bullet for a unit. entries: [(artifact basename, [(field, old, new)])]."""
    parts = []
    for name, changes in entries:
        parts.append(f"{name}: " + ", ".join(f"{f} `{o}` -> `{n}`" for f, o, n in changes))
    return (f"- {date} (lane RC, residual-closure RC H-3): artifact header convention rewrite "
            f"({'; '.join(parts)}); coverage.jsonl artifact_sha256 updated for the touched "
            f"artifact{'s' if len(entries) > 1 else ''}; route result (exit, diagnostic) checked "
            f"unchanged; only the named header lines changed "
            f"(scripts/test/family/convention_normalize.py).\n")


def build_plan(root, coverage):
    """Plan the header rewrites: a list of dicts in artifact order."""
    plan = []
    for art, rec in sorted(coverage.items()):
        path = root / art
        if not path.exists():
            continue
        raw = path.read_bytes()
        try:
            text = raw.decode("utf-8")
        except UnicodeDecodeError:
            plan.append({"artifact": art, "error": "not valid UTF-8", "changes": []})
            continue
        new, changes = rewrite_header(text, rec["language"], rec.get("lane", ""))
        if changes:
            plan.append({"artifact": art, "language": rec["language"], "old": raw,
                         "new": new.encode("utf-8"), "changes": changes,
                         "old_sha": rec["artifact_sha256"]})
    return plan


def route_pair(route, lang, rel):
    o = vr.run_outcome(route, lang, rel)
    return o.exit, o.diagnostic


def preflight_route(root, route_real, route_tmp_factory, plan):
    """Route result before vs after on temporary copies: [(rel, before, after)] that differ."""
    bad = []
    with tempfile.TemporaryDirectory() as td:
        route_tmp = route_tmp_factory(Path(td))
        for p in plan:
            rel = p["artifact"]
            before = route_pair(route_real, p["language"], rel)
            dst = Path(td) / rel
            dst.parent.mkdir(parents=True, exist_ok=True)
            dst.write_bytes(p["new"])
            after = route_pair(route_tmp, p["language"], rel)
            if before != after:
                bad.append((rel, before, after))
    return bad


def atomic_write_bytes(path, data):
    tmp = path.with_name(path.name + ".tmp")
    tmp.write_bytes(data)
    os.replace(tmp, path)


def apply_plan(root, route, plan, cat_changes, date):
    """Perform the rewrite with the in-place before/after route guard. Returns 0 or an exit code."""
    ledger_path = root / LEDGERS_REL / "coverage.jsonl"
    updates = {}
    for p in plan:
        # The old pin need not equal sha256(current bytes): 179 pins already lag
        # their artifacts. The new pin is always sha256 of the rewritten bytes.
        updates[p["artifact"]] = (p["old_sha"], sha256_bytes(p["new"]))
    # Everything that can fail is computed before the first write.
    new_ledger = update_ledger_text(ledger_path.read_text(), updates) if plan else None
    map_path = root / LEDGERS_REL / "catalogue-map.jsonl"
    new_map = update_catalogue_text(map_path.read_text(), cat_changes) if cat_changes else None
    by_unit = collections.OrderedDict()
    for p in plan:
        by_unit.setdefault(os.path.dirname(p["artifact"]), []).append(p)
    new_ver = {}
    for unit_dir, ps in by_unit.items():
        vpath = root / unit_dir / "VERIFICATION.md"
        entries = [(os.path.basename(p["artifact"]), p["changes"]) for p in ps]
        new_ver[vpath] = vr.append_section(vpath.read_text(encoding="utf-8"), PROV_HEADING,
                                           provenance_bullet(date, entries))

    before = {p["artifact"]: route_pair(route, p["language"], p["artifact"]) for p in plan}
    written = []
    try:
        for p in plan:
            atomic_write_bytes(root / p["artifact"], p["new"])
            written.append(p)
        for p in plan:
            after = route_pair(route, p["language"], p["artifact"])
            if after != before[p["artifact"]]:
                raise RuntimeError(f"route result changed for {p['artifact']}: {before[p['artifact']]} -> {after}")
    except Exception as e:  # restore every artifact; ledgers were not touched yet
        for p in written:
            atomic_write_bytes(root / p["artifact"], p["old"])
        print(f"ABORT: {e}; artifacts restored, ledgers untouched", file=sys.stderr)
        return 2

    # Ledgers and notes only after the guard passed.
    if new_ledger is not None:
        atomic_write_bytes(ledger_path, new_ledger.encode("utf-8"))
    if new_map is not None:
        atomic_write_bytes(map_path, new_map.encode("utf-8"))
    for vpath, vtext in new_ver.items():
        atomic_write_bytes(vpath, vtext.encode("utf-8"))
    return 0


def load_coverage(root):
    coverage = {}
    for line in (root / LEDGERS_REL / "coverage.jsonl").read_text().splitlines():
        if line.strip():
            r = json.loads(line)
            coverage[r["artifact"]] = r
    return coverage


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--apply", action="store_true", help="perform the rewrites (else census + plan only)")
    ap.add_argument("--yes", action="store_true", help="required with --apply")
    ap.add_argument("--root", type=Path, default=REPO, help="repo root (default: this checkout)")
    ap.add_argument("--bindir", type=Path, default=None,
                    help="route binaries (default: <root>/_build/install/default/bin)")
    ap.add_argument("--date", default=datetime.date.today().isoformat(), help="provenance date")
    args = ap.parse_args(argv)
    if args.apply and not args.yes:
        print("--apply requires --yes (inspect the census first)", file=sys.stderr)
        return 2
    root = args.root.resolve()
    bindir = args.bindir or root / "_build/install/default/bin"
    ledgers = root / LEDGERS_REL

    coverage = load_coverage(root)

    mismatches, padding_only, form_drift = [], [], []
    purpose_sep = []
    date_drift = []
    seen = collections.Counter()

    for art, rec in sorted(coverage.items()):
        path = root / art
        if not path.exists():
            continue
        keys = dict((k, (v, n)) for k, v, n in header_keys(path, rec["language"]))
        seen["artifacts_scanned"] += 1

        hl = keys.get("lane", ("", 0))[0]
        ll = rec.get("lane", "")
        if hl and ll and hl != ll:
            if lane_forms_match(hl, ll):
                padding_only.append((art, hl, ll))
            else:
                form_drift.append((art, hl, ll))
                mismatches.append((art, hl, ll))

        hp = keys.get("purpose", ("", 0))[0]
        if "+" in hp:
            purpose_sep.append((art, hp, hp.replace("+", "/")))

        hd = keys.get("date", ("", 0))[0]
        rev = rec.get("revision") or ""
        rd = re.match(r".*?(\d{4}-\d{2}-\d{2})", rev)
        if hd and rd and rd.group(1) > hd:
            date_drift.append((art, hd, rd.group(1)))

    map_text = (ledgers / "catalogue-map.jsonl").read_text()
    disp_text = (ledgers / "dispositions.jsonl").read_text()
    dispositions = {}
    for line in disp_text.splitlines():
        if line.strip():
            d = json.loads(line)
            dispositions[d.get("contract_id") or d.get("row_id") or ""] = d
    stale_map = []
    for line in map_text.splitlines():
        if not line.strip():
            continue
        c = json.loads(line)
        cc = c.get("contract_id") or c.get("row") or ""
        if str(cc) in STALE_CC:
            stale_map.append((cc, c.get("wave", "?"), dispositions.get(str(cc), {}).get("wave", "?")))

    print(f"artifacts scanned: {seen['artifacts_scanned']}")
    print(f"lane-id zero-padding mismatches (header vs coverage): {len(padding_only)}")
    print(f"lane-id form drift (pilot-/wave-/wN- or worse):        {len(form_drift)}")
    for art, h, l in form_drift[:10]:
        print(f"    {Path(art).name}: header '{h}' vs ledger '{l}'")
    print(f"purpose-token '+' separators (canonical '/'):          {len(purpose_sep)}")
    print(f"date headers older than revision date:                 {len(date_drift)}")
    print(f"stale catalogue-map rows (vs dispositions.jsonl):      {len(stale_map)}")
    for cc, mw, dw in stale_map:
        print(f"    {cc}: map wave '{mw}' vs dispositions wave '{dw}'")

    # ---- plan ----
    plan = build_plan(root, coverage)
    errors = [p for p in plan if "error" in p]
    plan = [p for p in plan if "error" not in p]
    units = collections.OrderedDict()
    for p in plan:
        units.setdefault(os.path.dirname(p["artifact"]), []).append(p)
    cat = plan_catalogue(map_text, disp_text)
    cat_changes = {cc: (old, new) for cc, old, new in cat if new}
    print()
    print(f"PLAN ({'apply' if args.apply else 'dry run, nothing is written'})")
    print(f"  header rewrites: {len(plan)} artifacts in {len(units)} units")
    for p in plan:
        pin = "ok" if sha256_bytes(p["old"]) == p["old_sha"] else "was already stale"
        print(f"    {p['artifact']}  [old pin {pin}]")
        for f, o, n in p["changes"]:
            print(f"        {f}: {o!r} -> {n!r}")
    for p in errors:
        print(f"    SKIP {p['artifact']}: {p['error']}")
    stale = sum(1 for p in plan if sha256_bytes(p["old"]) != p["old_sha"])
    print(f"  coverage.jsonl: {len(plan)} artifact_sha256 values updated (no other field); "
          f"{stale} of them replace a pin that already lagged the artifact bytes")
    print(f"  VERIFICATION.md: '{PROV_HEADING}' bullet added to {len(units)} units")
    print(f"  catalogue-map.jsonl: {len(cat)} stale rows")
    for cc, old, new in cat:
        print(f"    {cc}: wave {old!r} -> {new!r}" if new else
              f"    {cc}: wave {old!r}: dispositions carries no (different) wave; NOT rewritten")
    print("  dates: not rewritten (no stated rule); census only")

    # ---- route guard (pre-flight on temporary copies) ----
    have_bins = all((bindir / l).exists() for l in {p["language"] for p in plan})
    if not have_bins:
        print(f"  route check: binaries missing in {bindir}: skipped")
    else:
        route = vr.make_route(root, bindir)
        bad = preflight_route(root, route, lambda r: vr.make_route(r, bindir), plan)
        print(f"  route check (before vs after, temp copies): {len(plan) - len(bad)} unchanged, {len(bad)} differ")
        for rel, b, a in bad:
            print(f"    DIFFERS {rel}: {b} -> {a}")
        if bad:
            print("ABORT: route results would change; nothing written", file=sys.stderr)
            return 2

    if not args.apply:
        return 0
    if plan and not have_bins:
        print("ABORT: --apply needs the route binaries (--bindir)", file=sys.stderr)
        return 2
    rc = apply_plan(root, vr.make_route(root, bindir) if plan else None, plan, cat_changes, args.date)
    if rc:
        return rc
    print(f"applied: {len(plan)} artifact headers rewritten, {len(plan)} ledger digests updated, "
          f"{len(units)} provenance notes, {len(cat_changes)} catalogue-map rows")
    return 0


if __name__ == "__main__":
    sys.exit(main())
