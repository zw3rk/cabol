#!/usr/bin/env python3
"""Unit tests for register_draft_rewrite.py (synthetic repository, injected
blame function; no git needed)."""
import io
import json
import os
import sys
import tempfile
import unittest

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import register_draft_rewrite as R  # noqa: E402


def ledger_row(unit, note):
    return {"artifact": "a", "unit_id": unit, "language": "karda",
            "state": "recorded-gap", "note": note, "revision": ["x"]}


class Repo:
    def __init__(self, tmp, lim, ver, rows):
        self.root = tmp
        ud = os.path.join(tmp, R.UNIT_ROOT, "CU-001-x")
        os.makedirs(ud)
        self.lim = os.path.join(ud, "LIMITATIONS.md")
        self.ver = os.path.join(ud, "VERIFICATION.md")
        open(self.lim, "w").write(lim)
        open(self.ver, "w").write(ver)
        lp = os.path.join(tmp, R.LEDGER)
        os.makedirs(os.path.dirname(lp))
        self.ledger = lp
        open(lp, "w").write("".join(json.dumps(r) + "\n" for r in rows))


def run(repo, lanes, apply):
    def blame(root, rel):
        return lanes.get(os.path.basename(rel), [])
    out = io.StringIO()
    return R.run(repo.root, apply, blame_fn=blame, out=out), out.getvalue()


class T(unittest.TestCase):
    def mk(self, lim, lanes, rows=(), ver="# V\n"):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        return Repo(self.tmp.name, lim, ver, list(rows)), lanes

    def test_blame_lane_decides_and_mv_unchanged(self):
        repo, lanes = self.mk("a CBL-42 proposal\nb CBL-42 census\nc KRD-30\n",
                              {"LIMITATIONS.md": ["R4RI", "R4MV", "R4BS"]})
        run(repo, lanes, True)
        self.assertEqual(open(repo.lim).read(),
                         "a CBL-44 proposal\nb CBL-42 census\nc KRD-34\n")

    def test_undecidable_left_alone_and_reported(self):
        repo, lanes = self.mk("a CBL-42\n", {"LIMITATIONS.md": [None]})
        rep, out = run(repo, lanes, True)
        self.assertEqual(open(repo.lim).read(), "a CBL-42\n")
        self.assertIn("(left alone)", out)
        self.assertEqual(sum(1 for o in rep if not o.lane), 1)

    def test_heading_disagreement_reported(self):
        repo, lanes = self.mk("## R4RI census\nx CBL-42\n",
                              {"LIMITATIONS.md": [None, "R4BS"]})
        _, out = run(repo, lanes, False)
        self.assertIn("heading says R4RI, blame says R4BS", out)

    def test_ledger_tag_decides_and_prior_untouched(self):
        note = ("R4-CENSUS: x — [prior] old KRD-30 text || [R4RI] new KRD-30 "
                "and CBL-42 || [R4BS] KRD-30 here")
        repo, lanes = self.mk("n\n", {}, [ledger_row("CU-001-x", note)])
        before = open(repo.ledger).read()
        run(repo, lanes, True)
        row = json.loads(open(repo.ledger).read())
        self.assertEqual(row["note"],
                         "R4-CENSUS: x — [prior] old KRD-30 text || [R4RI] "
                         "new KRD-31 and CBL-44 || [R4BS] KRD-34 here")
        # only the note changed
        row2 = json.loads(before)
        row2["note"] = row["note"]
        self.assertEqual(json.dumps(row2) + "\n", open(repo.ledger).read())

    def test_ledger_bytes_outside_notes_unchanged(self):
        rows = [ledger_row("CU-001-x", "plain"),
                ledger_row("CU-002-x", "[R4RI] CBL-42"),
                ledger_row("CU-003-x", "[R4MV] KRD-30")]
        repo, lanes = self.mk("n\n", {}, rows)
        old = open(repo.ledger).read().split("\n")
        run(repo, lanes, True)
        new = open(repo.ledger).read().split("\n")
        self.assertEqual(old[0], new[0])
        self.assertEqual(old[2], new[2])
        self.assertEqual(new[1], json.dumps(dict(rows[1], note="[R4RI] CBL-44")))

    def test_idempotent_and_provenance(self):
        repo, lanes = self.mk("a CBL-42\n", {"LIMITATIONS.md": ["R4PI"]},
                              [ledger_row("CU-001-x", "[R4CL] KRD-30")])
        run(repo, lanes, True)
        snap = (open(repo.lim).read(), open(repo.ver).read(),
                open(repo.ledger).read())
        self.assertIn(R.PROV_HEADING, snap[1])
        self.assertIn("2026-10-13", snap[1])
        self.assertIn("CBL-42 → CBL-45", snap[1])
        # second apply: the lane map is stale on purpose, nothing may change
        run(repo, {"LIMITATIONS.md": ["R4PI"], "VERIFICATION.md": [None] * 20},
            True)
        self.assertEqual(snap, (open(repo.lim).read(), open(repo.ver).read(),
                                open(repo.ledger).read()))

    def test_dry_run_writes_nothing(self):
        repo, lanes = self.mk("a CBL-42\n", {"LIMITATIONS.md": ["R4RI"]})
        run(repo, lanes, False)
        self.assertEqual(open(repo.lim).read(), "a CBL-42\n")

    def test_id_boundaries(self):
        repo, lanes = self.mk("CBL-420 and XCBL-42 and CBL-42.\n",
                              {"LIMITATIONS.md": ["R4RI"]})
        run(repo, lanes, True)
        self.assertEqual(open(repo.lim).read(),
                         "CBL-420 and XCBL-42 and CBL-44.\n")


if __name__ == "__main__":
    unittest.main()
