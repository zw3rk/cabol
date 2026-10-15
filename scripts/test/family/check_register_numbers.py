#!/usr/bin/env python3
"""Fail when a language-family register gives one rule number to two entries.

A rule heading is a line ``**ID —`` or ``### ID —`` (``**Add ID —`` counts;
``**New rule ID —`` is a lead-in, not a second entry). A blockquote heading
of the same id within five lines of a non-quoted heading is that rule's
restatement, not another entry.
"""
import os
import re
import sys

SECTIONS = (
    "lode/language-family/corpus-translation-2026-09-17/sections/cabol.md",
    "lode/language-family/corpus-translation-2026-09-17/sections/adabasic.md",
    "lode/language-family/corpus-translation-2026-09-17/sections/karda.md",
    "lode/language-family/corpus-translation-2026-09-17/sections/pascard.md",
    "lode/language-family/corpus-translation-2026-09-17/sections/cardalog.md",
)
HEADING_RE = re.compile(
    r"^(?P<quote>> )?(?:\*\*|### )(?:Add )?"
    r"(?P<id>(?:CBL|ABA|KRD|PAS|CLG)-\d+) —")


def duplicate_headings(text):
    """Return {id: [line numbers]} for ids that head more than one entry."""
    lines = text.split("\n")
    raw = []
    for i, line in enumerate(lines, 1):
        if line.startswith("**New rule "):
            continue
        m = HEADING_RE.match(line)
        if m:
            raw.append((i, m.group("id"), bool(m.group("quote"))))
    kept = []
    for i, ident, quote in raw:
        if quote and any(
                (not q) and ident == ident2 and abs(i - j) <= 5
                for j, ident2, q in raw):
            continue
        kept.append((i, ident))
    by = {}
    for i, ident in kept:
        by.setdefault(ident, []).append(i)
    return {ident: nums for ident, nums in by.items() if len(nums) > 1}


def main(argv=None):
    root = os.getcwd() if not argv else argv[0]
    bad = 0
    for rel in SECTIONS:
        path = os.path.join(root, rel)
        with open(path, encoding="utf-8") as fh:
            text = fh.read()
        dups = duplicate_headings(text)
        if not dups:
            print("%s: no duplicate rule numbers" % rel)
            continue
        bad += 1
        for ident in sorted(dups):
            print("%s: %s on lines %s" % (
                rel, ident, ", ".join(str(n) for n in dups[ident])))
    if bad:
        print("duplicate rule numbers in %d register(s)" % bad)
        return 1
    print("registers: no duplicate rule numbers")
    return 0


if __name__ == "__main__":
    sys.exit(main())
