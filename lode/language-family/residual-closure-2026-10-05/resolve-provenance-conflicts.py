#!/usr/bin/env python3
"""Merge-time conflict resolver for lane-keyed provenance sections.

The R1 lanes append per-lane provenance/disposition sections under headings
like `## R1 <SLUG> provenance` to unit VERIFICATION.md/LIMITATIONS.md files
they own. Units shared by several lanes (CU-212, CU-201, CU-160, CU-132,
...) conflict at serial merge time when two lanes appended at the same
spot; the mechanically-correct resolution is to keep BOTH sides (HEAD's
sections first — they merged earlier — then the incoming branch's).

This resolver handles exactly that class: every unmerged path must be a
unit VERIFICATION.md or LIMITATIONS.md under examples/corpus-idiomatic/;
each conflict hunk is replaced by HEAD-part + blank line + branch-part;
any other unmerged file (or a hunk shape it cannot fully resolve) fails,
leaving the merge to be aborted by the caller. Files are git-added on
success. Exit 0 = all conflicts resolved; 3 = conflict class not handled.
"""
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
ALLOWED = re.compile(
    r"^examples/corpus-idiomatic/[^/]+/[^/]+/(VERIFICATION|LIMITATIONS)\.md$")
MARKER = re.compile(
    r"<<<<<<< HEAD\n(.*?)\n?=======\n(.*?)>>>>>>> [^\n]*\n", re.S)

out = subprocess.run(["git", "status", "--porcelain"],
                     cwd=ROOT, capture_output=True, text=True).stdout
unmerged = [l[3:] for l in out.splitlines() if l.startswith("UU ") or l.startswith("AA ")]
if not unmerged:
    print("resolver: no unmerged paths")
    sys.exit(0)

for path in unmerged:
    if not ALLOWED.match(path):
        print(f"resolver: REFUSING non-provenance conflict: {path}", file=sys.stderr)
        sys.exit(3)
    p = ROOT / path
    text = p.read_text()
    resolved, n = MARKER.subn(
        lambda m: (m.group(1).rstrip("\n") + "\n\n" + m.group(2).lstrip("\n")),
        text)
    if resolved.count("<<<<<<<") or resolved.count(">>>>>>>"):
        print(f"resolver: incomplete resolution in {path}", file=sys.stderr)
        sys.exit(3)
    p.write_text(resolved)
    subprocess.run(["git", "add", "--", path], cwd=ROOT, check=True)
    print(f"resolver: kept both sides in {path} ({n} hunk(s))")

sys.exit(0)
