#!/usr/bin/env python3
"""Normalize absolute artifact keys in the coverage ledger to repo-relative
(controller-owned, scripted + commit-reasoned per goal §0.7).

The ledger records 43 rows with artifact keys spelled
"/Users/angerman/Projects/zw3rk/cabol/examples/..." — an artifact of the
pre-lock sweep era. Consequences measured by the R1 review wave: worktree
route sweeps resolve those rows against the controller checkout
(conservative for REGRESS, wrong copies for IMPROVE), and lane
dispositions carrying the repo-relative spelling abort the scripted flip.
This script rewrites the absolute prefix to the repo-relative form,
leaving every other byte of every row identical. Idempotent; refuses to
touch anything but the artifact field; verifies row count and sha fields
unchanged; atomic same-dir replace.
"""
import json
import os
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
LEDGER = ROOT / "corpus-idiomatic/cardano-2026-08-29/coverage.jsonl"
PREFIX = str(ROOT) + "/"

rows = [json.loads(l) for l in LEDGER.read_text().splitlines() if l.strip()]
before = sum(1 for r in rows if r["artifact"].startswith(PREFIX))
mode = LEDGER.stat().st_mode & 0o777
tmp = tempfile.NamedTemporaryFile("w", dir=LEDGER.parent, delete=False)
try:
    for r in rows:
        if r["artifact"].startswith(PREFIX):
            r["artifact"] = r["artifact"][len(PREFIX):]
        tmp.write(json.dumps(r) + "\n")
    tmp.close()
    os.chmod(tmp.name, mode)
    os.replace(tmp.name, LEDGER)
except BaseException:
    if not tmp.closed:
        tmp.close()
    if Path(tmp.name).exists():
        os.unlink(tmp.name)
    raise

after = [json.loads(l) for l in LEDGER.read_text().splitlines() if l.strip()]
assert len(after) == len(rows), "row count changed"
assert not any(r["artifact"].startswith(PREFIX) for r in after), "absolute keys remain"
assert all(a["artifact_sha256"] == b["artifact_sha256"] for a, b in zip(after, rows)), "sha changed"
print(f"normalized {before} absolute artifact keys to repo-relative; "
      f"{len(after)} rows, sha fields unchanged")
