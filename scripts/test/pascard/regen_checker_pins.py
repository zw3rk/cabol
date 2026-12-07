#!/usr/bin/env python3
"""Regenerate lane 88 r32 checker pins (review r31 N1 c09/c10/c21).

Two pin sets, both enforced by scripts/test/pascard/check_corpus_records.py:

1. Line cites. Every ``path:lines`` source cite in a unit .pascard header,
   in the unit's own LIMITATIONS.md ## pascard section, and in any
   battery row ``why`` is pinned in
   scripts/test/pascard/checker_cite_pins.txt. A cite edit (c09: a row
   cite interval.py:NNN rewritten; c10: a header cite pointed at a
   nonexistent line) changes the extracted set and fails the checker
   until a human re-runs this script and reviews the diff.
2. Prefail artifact shas. Every ``*.prefail.json`` records the sha256 of
   its ``artifact`` file (a retired-form ``.head.pascard`` snapshot or
   the live unit source). Repointing the artifact (c21) or editing its
   content fails the checker until this script re-pins.

Usage: regen_checker_pins.py [--root TREE] [--write]
Without --write, prints what would change. With --write, rewrites the
manifest and the prefail jsons (same json.dumps indent=1, no trailing
newline convention as the committed files).
"""

from __future__ import annotations

import argparse
import hashlib
import json
import re
import sys
from pathlib import Path

REPO = Path(__file__).resolve().parents[3]
UNITS = Path("examples/corpus-idiomatic/cardano-2026-08-29")
CORPUS = Path("corpus-idiomatic/cardano-2026-08-29")
MANIFEST = Path("scripts/test/pascard/checker_cite_pins.txt")

CITE_RX = re.compile(
    r"[A-Za-z0-9_][A-Za-z0-9_./-]*\.(?:py|hs|ak|scala|ts|js|cabal|md|yaml"
    # Lane 88 r33: comma-separated line lists (file:19,29) pin every
    # listed line; the old tail matched only the first.
    r"|yml|json|toml|lock|sh|plutus|uplc):\d+(?:-\d+)?(?:,\d+(?:-\d+)?)*")


def _is_pascard_battery(j: dict) -> bool:
    """Wave 3A: the r*-batteries dirs are shared with the other frontends
    (r31 carries Karda batteries beside PasCard ones); only batteries whose
    artifact is a .pascard file are PasCard evidence."""
    art = j.get("artifact") or ""
    return not art or art.endswith(".pascard")


def extract_cites(root: Path) -> list[str]:
    cites: set[str] = set()
    for f in sorted((root / UNITS).glob("*/*.pascard")):
        head = f.read_text(encoding="utf-8").split("*)")[0]
        cites.update(CITE_RX.findall(head))
    # r35 B1: the unit's own LIMITATIONS.md ## pascard section is part
    # of the cite universe (linkage-checked); other languages'
    # sections are never read.
    for f in sorted((root / UNITS).glob("*/LIMITATIONS.md")):
        m = re.search(r"^## pascard\n(.*?)(?=^## |\Z)",
                      f.read_text(encoding="utf-8", errors="replace"),
                      re.S | re.M)
        if m:
            cites.update(CITE_RX.findall(m.group(1)))
    for b in sorted((root / CORPUS).glob("r*-batteries/CU-*.json")):
        if b.name.endswith(".params.json"):
            continue
        try:
            j = json.loads(b.read_text(encoding="utf-8"))
        except json.JSONDecodeError:
            continue
        if not _is_pascard_battery(j):
            continue
        for r in j.get("rows", []):
            cites.update(CITE_RX.findall(r.get("why", "") or ""))
    return sorted(cites)


def pin_prefails(root: Path, write: bool) -> list[str]:
    changed: list[str] = []
    for b in sorted((root / CORPUS).glob("r*-batteries/*.prefail.json")):
        s = b.read_text(encoding="utf-8")
        j = json.loads(s)
        if not _is_pascard_battery(j):
            continue
        art = root / (j.get("artifact") or "")
        if not art.is_file():
            changed.append("%s: artifact missing %s" % (b.name, j.get("artifact")))
            continue
        sha = hashlib.sha256(art.read_bytes()).hexdigest()
        if j.get("artifact_sha256") != sha:
            changed.append("%s: pin %s" % (b.name, sha[:16]))
            if write:
                # Lane 88 r33: skip the stale pin key in the copy loop —
                # otherwise the old value overwrites the fresh pin and
                # --write silently no-ops on an already-pinned file.
                out: dict = {}
                for k, v in j.items():
                    if k == "artifact_sha256":
                        continue
                    out[k] = v
                    if k == "artifact":
                        out["artifact_sha256"] = sha
                b.write_text(json.dumps(out, indent=1), encoding="utf-8")
    return changed


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--root", type=Path, default=REPO)
    ap.add_argument("--write", action="store_true")
    args = ap.parse_args()
    root = args.root
    cites = extract_cites(root)
    man = root / MANIFEST
    old = man.read_text(encoding="utf-8").splitlines() if man.exists() else []
    if old != cites:
        print("cites: manifest %d lines, extracted %d" % (len(old), len(cites)))
        for c in sorted(set(cites) - set(old))[:20]:
            print("  + " + c)
        for c in sorted(set(old) - set(cites))[:20]:
            print("  - " + c)
        if args.write:
            man.write_text("\n".join(cites) + "\n", encoding="utf-8")
            print("wrote " + str(man))
    else:
        print("cites: manifest matches (%d)" % len(cites))
    changed = pin_prefails(root, args.write)
    if changed:
        print("prefail shas: %d to pin" % len(changed))
        for c in changed[:10]:
            print("  " + c)
        if not args.write:
            print("(rerun with --write)")
    else:
        print("prefail shas: all pinned")
    return 0


if __name__ == "__main__":
    sys.exit(main())
