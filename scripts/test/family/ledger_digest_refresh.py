#!/usr/bin/env python3
"""Refresh stale `artifact_sha256` pins in the corpus ledger.

A ledger row pins the sha256 of its artifact. Work that rewrites an artifact
must update the pin; where that was missed, the pin is stale. This tool lists
the stale rows (default, read-only, exit 1 if any) and, with --apply --yes,
replaces exactly the digest of each stale row by the digest of the file.

Nothing else changes: each affected line is edited as text (the old digest
occurs exactly once in it), the row order and every other byte stay as they
are, and the write is atomic.

Usage:
  python3 scripts/test/family/ledger_digest_refresh.py            # check
  python3 scripts/test/family/ledger_digest_refresh.py --apply --yes
"""
import argparse
import hashlib
import json
import os
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
LEDGER = "corpus-idiomatic/cardano-2026-08-29/coverage.jsonl"


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--root", default=str(ROOT))
    ap.add_argument("--apply", action="store_true")
    ap.add_argument("--yes", action="store_true")
    args = ap.parse_args()
    if args.apply and not args.yes:
        print("ERROR: --apply needs --yes", file=sys.stderr)
        return 2
    root = Path(args.root)
    ledger = root / LEDGER
    raw = ledger.read_bytes().decode("utf-8")
    lines = raw.split("\n")
    out, stale = [], []
    for line in lines:
        if not line.strip():
            out.append(line)
            continue
        row = json.loads(line)
        path = root / row["artifact"]
        if not path.is_file():
            print(f"ERROR: missing artifact {row['artifact']}", file=sys.stderr)
            return 2
        new = hashlib.sha256(path.read_bytes()).hexdigest()
        old = row["artifact_sha256"]
        if new == old:
            out.append(line)
            continue
        if line.count(old) != 1:
            print(f"ERROR: digest not unique in the row of {row['artifact']}", file=sys.stderr)
            return 2
        stale.append((row["unit_id"], row["language"], old, new))
        out.append(line.replace(old, new))
    by_lang = {}
    for _, lang, _, _ in stale:
        by_lang[lang] = by_lang.get(lang, 0) + 1
    print(f"rows: {sum(1 for l in lines if l.strip())}; stale digests: {len(stale)} {by_lang}")
    for unit, lang, old, new in stale:
        print(f"  {unit} {lang}: {old[:12]} -> {new[:12]}")
    if not stale:
        return 0
    if not args.apply:
        return 1
    fd, tmp = tempfile.mkstemp(dir=str(ledger.parent), prefix=".coverage-", suffix=".part")
    try:
        with os.fdopen(fd, "wb") as handle:
            handle.write("\n".join(out).encode("utf-8"))
        os.chmod(tmp, ledger.stat().st_mode & 0o777)
        os.replace(tmp, ledger)
    except BaseException:
        if os.path.exists(tmp):
            os.unlink(tmp)
        raise
    print(f"applied: {len(stale)} digests refreshed")
    return 0


if __name__ == "__main__":
    sys.exit(main())
