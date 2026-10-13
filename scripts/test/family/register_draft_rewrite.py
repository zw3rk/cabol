#!/usr/bin/env python3
"""Rewrite the DRAFT register ids of the R4 census wave to their FINAL ids.

Six R4 lanes (MV, MO, RI, PI, CL, BS) proposed register entries under
colliding draft ids (CBL-42, PAS-27, ABA-37, KRD-30, CLG-29). The controller
ruled the final ids (FINAL below). Lane-written corpus notes still cite the
draft ids; this tool finds each occurrence, decides which lane wrote it and
replaces it with that lane's final id.

Scope (and nothing else):
  * examples/corpus-idiomatic/cardano-2026-08-29/*/{LIMITATIONS,VERIFICATION}.md
    The lane comes from `git blame` (the introducing commit's subject starts
    with `residual-closure(R4xx)`). A lane-keyed heading (`## R4RI ...`) above
    the line is a cross-check; a disagreement is reported, blame wins.
  * corpus-idiomatic/cardano-2026-08-29/coverage.jsonl, `note` fields only.
    The lane is the tag (`[R4RI]`, `[prior]`, ...) of the note part that
    holds the occurrence. `[prior]` parts are never changed.

R4MV keeps its ids. An occurrence whose lane cannot be decided is reported
and left alone. Default is a dry run; `--apply --yes` writes. Each touched
unit gets a `## R4 register numbering provenance` section in VERIFICATION.md
(appended after the existing sections; skipped when already present).
A second apply changes nothing.
"""
import argparse
import json
import os
import re
import subprocess
import sys

DATE = "2026-10-13"
LANES = ("R4MV", "R4MO", "R4RI", "R4PI", "R4CL", "R4BS")
DRAFTS = ("CBL-42", "PAS-27", "ABA-37", "KRD-30", "CLG-29")
# lane -> {draft id -> final id}. R4MV keeps its draft ids.
FINAL = {
    "R4MV": {d: d for d in DRAFTS},
    "R4MO": {"CBL-42": "CBL-43"},
    "R4RI": {"CBL-42": "CBL-44", "KRD-30": "KRD-31"},
    "R4PI": {"CBL-42": "CBL-45", "PAS-27": "PAS-28", "ABA-37": "ABA-38",
             "KRD-30": "KRD-32", "CLG-29": "CLG-30"},
    "R4CL": {"CBL-42": "CBL-46", "KRD-30": "KRD-33"},
    "R4BS": {"KRD-30": "KRD-34", "CBL-42": "CBL-47", "ABA-37": "ABA-39",
             "PAS-27": "PAS-29", "CLG-29": "CLG-31"},
}
UNIT_ROOT = "examples/corpus-idiomatic/cardano-2026-08-29"
LEDGER = "corpus-idiomatic/cardano-2026-08-29/coverage.jsonl"
NOTE_FILES = ("LIMITATIONS.md", "VERIFICATION.md")
PROV_HEADING = "## R4 register numbering provenance"

DRAFT_RE = re.compile(r"(?<![A-Za-z0-9-])(" + "|".join(DRAFTS) + r")(?![A-Za-z0-9-])")
SUBJECT_RE = re.compile(r"^residual-closure\((R4(?:MV|MO|RI|PI|CL|BS))\)")
HEADING_LANE_RE = re.compile(r"^#{1,6} .*?\b(R4(?:MV|MO|RI|PI|CL|BS))\b")
TAG_RE = re.compile(r"(?:^|\|\| |— )\[(R4[A-Z0-9]+|prior)\]")


class Occ:
    """One draft-id occurrence. lane None = undecidable."""

    def __init__(self, where, line, lane, old, note=""):
        self.where, self.line, self.lane, self.old = where, line, lane, old
        self.note = note
        self.new = FINAL[lane].get(old) if lane in FINAL else None

    @property
    def changes(self):
        return self.new is not None and self.new != self.old


# ---------------------------------------------------------------- unit notes

def scan_unit_text(where, text, line_lanes):
    """Occurrences in one note file. line_lanes[i] is the blame lane of line
    i+1 (None when unknown). The provenance section written by this tool is
    skipped (it names draft ids on purpose)."""
    out = []
    heading_lane = None
    in_prov = False
    for i, line in enumerate(text.split("\n")):
        if line.startswith("#"):
            in_prov = line.startswith(PROV_HEADING)
            m = HEADING_LANE_RE.match(line)
            heading_lane = m.group(1) if m else (
                None if line.startswith("## ") else heading_lane)
        if in_prov:
            continue
        for m in DRAFT_RE.finditer(line):
            lane = line_lanes[i] if i < len(line_lanes) else None
            note = ""
            if lane and heading_lane and lane != heading_lane:
                note = "heading says %s, blame says %s" % (heading_lane, lane)
            out.append(Occ(where, i + 1, lane, m.group(1), note))
    return out


def rewrite_unit_text(text, occs):
    """Apply the occurrences (all of one file) to its text. All occurrences
    on one line share one lane, so the replacement is keyed by (line, id)."""
    new_for = {(o.line, o.old): o.new for o in occs if o.changes}
    lines = text.split("\n")
    for i, line in enumerate(lines):
        lines[i] = DRAFT_RE.sub(
            lambda m: new_for.get((i + 1, m.group(1)), m.group(1)), line)
    return "\n".join(lines)


def add_provenance(text, occs):
    """Append the provenance section listing the replacements (idempotent)."""
    if PROV_HEADING in text:
        return text
    pairs = []
    for o in occs:
        p = "%s → %s" % (o.old, o.new)
        if o.changes and p not in pairs:
            pairs.append(p)
    if not pairs:
        return text
    body = text if text.endswith("\n") else text + "\n"
    return (body + "\n" + PROV_HEADING + "\n\n- " + DATE +
            ": draft register ids of the R4 census wave replaced by the final"
            " ids (lane of each line decided by git blame): " +
            ", ".join(pairs) + ".\n")


# -------------------------------------------------------------------- ledger

def note_parts(note):
    """[(start, end, tag)] spans of the lane-tagged parts of a note."""
    tags = [(m.start(1) - 1, m.group(1)) for m in TAG_RE.finditer(note)]
    spans = []
    for k, (pos, tag) in enumerate(tags):
        end = tags[k + 1][0] if k + 1 < len(tags) else len(note)
        spans.append((pos, end, tag))
    return spans


def scan_note(where, note):
    out = []
    spans = note_parts(note)
    for m in DRAFT_RE.finditer(note):
        tag = None
        for s, e, t in spans:
            if s <= m.start() < e:
                tag = t
        lane = tag if tag in FINAL else None
        o = Occ(where, 0, lane, m.group(1),
                "" if lane else "part tag %s" % tag)
        o.pos = m.start()
        out.append(o)
    return out


def rewrite_note(note, occs):
    ch = sorted([o for o in occs if o.changes], key=lambda o: o.pos, reverse=True)
    for o in ch:
        note = note[:o.pos] + o.new + note[o.pos + len(o.old):]
    return note


def plan_ledger(raw):
    """Returns (new_raw, occurrences, touched_rows). Only `note` changes."""
    lines = raw.split("\n")
    allocs, touched = [], 0
    for i, line in enumerate(lines):
        if not line.strip() or not DRAFT_RE.search(line):
            continue
        row = json.loads(line)
        if json.dumps(row) != line:
            raise SystemExit("ledger line %d does not round-trip" % (i + 1))
        note = row.get("note", "")
        where = "%s %s" % (row.get("unit_id"), row.get("language"))
        occs = scan_note(where, note)
        for o in occs:
            o.line = i + 1
        allocs += occs
        if any(o.changes for o in occs):
            row["note"] = rewrite_note(note, occs)
            lines[i] = json.dumps(row)
            touched += 1
    return "\n".join(lines), allocs, touched


# ----------------------------------------------------------------- git glue

def git(root, *args):
    return subprocess.run(["git", "-C", root] + list(args), check=True,
                          capture_output=True, text=True).stdout


def git_blame_lanes(root, relpath):
    """Lane per line from the introducing commit's subject."""
    out = git(root, "blame", "--porcelain", "--", relpath)
    subjects, lanes, cur = {}, [], None
    for ln in out.split("\n"):
        m = re.match(r"^([0-9a-f]{40}) \d+ \d+", ln)
        if m:
            cur = m.group(1)
        elif ln.startswith("\t"):
            if cur not in subjects:
                subjects[cur] = git(root, "log", "-1", "--format=%s", cur).strip() \
                    if set(cur) != {"0"} else ""
            sm = SUBJECT_RE.match(subjects[cur])
            lanes.append(sm.group(1) if sm else None)
    return lanes


def unit_files(root):
    base = os.path.join(root, UNIT_ROOT)
    for u in sorted(os.listdir(base)):
        for n in NOTE_FILES:
            p = os.path.join(base, u, n)
            if os.path.isfile(p):
                yield u, n, p


def run(root, apply, blame_fn=git_blame_lanes, out=sys.stdout):
    report = []
    unit_changes = {}
    texts = {}
    for u, n, p in unit_files(root):
        text = open(p, encoding="utf-8").read()
        if not DRAFT_RE.search(text):
            continue
        rel = os.path.relpath(p, root)
        occs = scan_unit_text(rel, text, blame_fn(root, rel))
        report += occs
        texts[p] = (text, occs)
    lp = os.path.join(root, LEDGER)
    raw = open(lp, encoding="utf-8").read()
    new_raw, locs, ltouched = plan_ledger(raw)
    report += locs
    for o in report:
        tag = "KEEP" if o.new == o.old and o.lane else (
            "SKIP" if not o.lane else "WRITE")
        out.write("%s:%d lane=%s %s -> %s %s%s\n" % (
            o.where, o.line, o.lane or "?", o.old, o.new or "(left alone)",
            "[" + tag + "]", ("  !! " + o.note) if o.note else ""))
    und = [o for o in report if not o.lane]
    out.write("summary: %d occurrences, %d to write, %d undecidable, "
              "%d ledger rows\n" % (len(report),
                                    sum(1 for o in report if o.changes),
                                    len(und), ltouched))
    if not apply:
        return report
    by_unit = {}
    for p, (text, occs) in texts.items():
        if any(o.changes for o in occs):
            by_unit.setdefault(os.path.dirname(p), []).append((p, text, occs))
    for d, items in by_unit.items():
        allo = [o for _, _, os_ in items for o in os_]
        for p, text, occs in items:
            with open(p, "w", encoding="utf-8") as f:
                f.write(rewrite_unit_text(text, occs))
        vp = os.path.join(d, "VERIFICATION.md")
        if os.path.isfile(vp):
            with open(vp, encoding="utf-8") as f:
                vt = f.read()
            with open(vp, "w", encoding="utf-8") as f:
                f.write(add_provenance(vt, allo))
    if new_raw != raw:
        tmp = lp + ".tmp"
        with open(tmp, "w", encoding="utf-8") as f:
            f.write(new_raw)
        os.replace(tmp, lp)
    return report


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--root", default=None)
    ap.add_argument("--apply", action="store_true")
    ap.add_argument("--yes", action="store_true")
    a = ap.parse_args(argv)
    root = a.root or subprocess.run(
        ["git", "rev-parse", "--show-toplevel"], capture_output=True,
        text=True, check=True).stdout.strip()
    if a.apply and not a.yes:
        sys.exit("--apply needs --yes")
    run(root, a.apply)


if __name__ == "__main__":
    main()
