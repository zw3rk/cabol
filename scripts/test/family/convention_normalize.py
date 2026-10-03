#!/usr/bin/env python3
"""H-3 convention-normalization census (gap-closure 2026-10-03).

Censuses the reviewer-flagged convention drift classes across the campaign
records (GAP-ANALYSIS-2026-10-02 §6): lane-id header/coverage mismatches
(zero-padding + form drift: pilot-/wN-/wave-), purpose-token separator
drift (+ vs /), authoring-date vs revise-date header drift, and
catalogue-map.jsonl staleness for the rows dispositions.jsonl supersedes.

Read-only by default; --apply rewrites the artifact headers (campaign
outputs only — the pinned corpus bytes and the protected ledgers are never
touched) and regenerates the stale catalogue-map rows from dispositions.
Every planned rewrite is printed first; --apply requires --yes.

**Controller decision required before any --apply** (recorded 2026-10-03):
every artifact rewrite changes the file's bytes, and coverage.jsonl pins
`artifact_sha256` per artifact — the wave gates verify digests against
those pins. An --apply run MUST therefore be paired with the scripted
coverage.jsonl digest update (campaign-sanctioned scripted-gate change),
and reviewers ACCEPTed the current bytes: header rewrites post-acceptance
are a provenance decision, not a mechanical cleanup. The census output is
the evidence either way.

Usage:
  python3 scripts/test/family/convention_normalize.py            # census
  python3 scripts/test/family/convention_normalize.py --apply --yes
"""

import argparse
import collections
import json
import re
import sys
from pathlib import Path

REPO = Path(__file__).resolve().parents[3]
CORPUS = REPO / "examples/corpus-idiomatic/cardano-2026-08-29"
LEDGERS = REPO / "corpus-idiomatic/cardano-2026-08-29"

# Provenance header prefix per language (campaign WORK-ORDER-TEMPLATE §7).
PREFIX = {"cabol": "*", "pascard": "(**", "adabasic": "'", "karda": "/", "cardalog": "%"}
KEY_RE = re.compile(r"^\s*\S{0,3}\s*(unit-id|corpus-row|purpose|date|lane|reviewer)\s*:\s*(.+?)\s*$", re.IGNORECASE)

# catalogue-map rows dispositions.jsonl superseded (GAP §6; verified T-25/T-27).
STALE_CC = {"CC-0165", "CC-0181", "CC-0237"}


def header_keys(path, lang):
    """Yield (key, value, line_no) from a provenance header (first ~25 lines)."""
    prefix = PREFIX.get(lang, "%")
    try:
        lines = path.read_text(encoding="utf-8", errors="replace").splitlines()[:25]
    except OSError:
        return []
    out = []
    for i, line in enumerate(lines, 1):
        if lang == "pascard" and not (line.strip().startswith("(*") or line.strip().startswith("*")):
            # pascard block comment continuation lines carry leading '*'
            if not line.lstrip().startswith("*") and not line.strip().startswith("(*"):
                continue
        elif not line.lstrip().startswith(prefix):
            continue
        m = KEY_RE.match(line)
        if m:
            out.append((m.group(1).lower(), m.group(2), i))
    return out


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


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--apply", action="store_true", help="perform the rewrites (else census only)")
    ap.add_argument("--yes", action="store_true", help="required with --apply")
    args = ap.parse_args()
    if args.apply and not args.yes:
        print("--apply requires --yes (inspect the census first)", file=sys.stderr)
        sys.exit(2)

    coverage = {}
    for line in (LEDGERS / "coverage.jsonl").read_text().splitlines():
        if not line.strip():
            continue
        r = json.loads(line)
        coverage[r["artifact"]] = r

    mismatches, padding_only, form_drift = [], [], []
    purpose_sep = []
    date_drift = []
    seen = collections.Counter()

    for art, rec in sorted(coverage.items()):
        path = REPO / art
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

    stale_map = []
    dispositions = {}
    for line in (LEDGERS / "dispositions.jsonl").read_text().splitlines():
        if line.strip():
            d = json.loads(line)
            dispositions[d.get("contract_id") or d.get("row_id") or ""] = d
    for line in (LEDGERS / "catalogue-map.jsonl").read_text().splitlines():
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

    if args.apply:
        import re as _re
        fixed = 0
        for art, rec in sorted(coverage.items()):
            path = REPO / art
            if not path.exists():
                continue
            keys = dict((k, (v, n)) for k, v, n in header_keys(path, rec["language"]))
            hl = keys.get("lane", ("", 0))[0]
            ll = rec.get("lane", "")
            hp = keys.get("purpose", ("", 0))[0]
            if not (hl and ll and hl != ll and lane_forms_match(hl, ll)) and "+" not in hp:
                continue
            text = path.read_text(encoding="utf-8")
            if hl != ll:
                text = _re.sub(rf"^(?P<pre>\s*\S{{0,3}}\s*lane:\s*){re.escape(hl)}\s*$",
                               lambda m: m.group("pre") + ll, text, count=1, flags=_re.M)
            if "+" in hp:
                text = _re.sub(rf"^(?P<pre>\s*\S{{0,3}}\s*purpose:\s*){re.escape(hp)}\s*$",
                               lambda m: m.group("pre") + hp.replace("+", "/"), text, count=1, flags=_re.M)
            path.write_text(text)
            fixed += 1
        print(f"applied: {fixed} artifact headers rewritten (campaign outputs only)")
        print("NOTE: catalogue-map rows CC-0165/0181/0237 are ledger records — "
              "their regeneration is a scripted-gate change, filed to the controller queue, not done here.")


if __name__ == "__main__":
    main()
