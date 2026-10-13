#!/usr/bin/env python3
"""Unit tests for verification_rebaseline.py (synthetic files, fake route)."""

import json
import os
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import verification_rebaseline as vr  # noqa: E402

UNIT = "CU-900-demo"
UDIR = f"examples/corpus-idiomatic/cardano-2026-08-29/{UNIT}"
EXT = {"cabol": "cabol", "pascard": "pascard", "adabasic": "abas", "karda": "karda", "cardalog": "clog"}


def block(lang, ext_code, state, diag, command=None, extra=""):
    sub = "check" if lang in ("karda", "cardalog") else "parse"
    cmd = command or f"`dune exec {lang} -- {sub} <artifact>` (executed via _build/install/default/bin/{lang}, snapshot copy)"
    return (f"## {lang}\n\n- command: {cmd}\n- exit: {ext_code}\n- mechanical state: {state}\n"
            f"- diagnostic: {diag}\n{extra}\n")


HEAD = "# Verification — CU-900-demo\n\n- date: 2026-09-23\n- narrative: keep me  \n\n"
NOTE = "- controller r1 gate note: moved the key block\n  (continuation line, two-space indent).\n"
OLD_DIAG = "error: [X] /Users/someone/old/checkout/" + UDIR + "/CU-900-demo.cabol:295:36"


def sample():
    return (HEAD
            + block("cabol", 1, vr.PRELOCK, OLD_DIAG)
            + block("pascard", 0, vr.CLEAN + " (controller re-gate 2026-09-30)", "name: Demo", extra="\n" + NOTE)
            + block("adabasic", 1, vr.PRELOCK, "old")
            + block("karda", 1, vr.PRELOCK, "karda vector: empty")
            + block("cardalog", 1, vr.PRELOCK, "old")
            + "## R4 R4RI provenance\n\n- 2026-10-13 earlier lane note\n")


def fake_route(table):
    def route(lang, artifact_rel):
        code, so, se = table[lang]
        return code, so, se
    return route


GOOD = {
    "cabol": (0, f"Successfully parsed: {UDIR}/CU-900-demo.cabol\nContract: DEMO\n", ""),
    "pascard": (0, "name: Demo\n", ""),
    "adabasic": (0, "contract: D\ntarget: PlutusV3\n", ""),
    "karda": (1, "", "karda vector: empty\n"),
    "cardalog": (1, "", f"cardalog check: E: /abs/co/{UDIR}/CU-900-demo.clog:3:4: bad\nsecond line\n"),
}


def outcomes(table=GOOD):
    return {l: vr.run_outcome(fake_route(table), l, "x") for l in vr.LANGS}


class RebaselineText(unittest.TestCase):
    def test_only_four_bullets_change_and_rest_is_byte_identical(self):
        old = sample()
        new, changed, skipped, kept = vr.rebaseline_text(old, outcomes())
        self.assertFalse(skipped)
        # cabol: all four fields; pascard: command only (state suffix kept, diag same)
        self.assertEqual(set(changed["cabol"]), {"command", "exit", "state", "diagnostic"})
        self.assertEqual(changed["pascard"], ["command"])
        self.assertEqual(changed["karda"], ["command"])  # snapshot-copy suffix only
        ol, nl = old.splitlines(True), new.splitlines(True)
        self.assertEqual(len(ol), len(nl))
        diff = [i for i, (a, b) in enumerate(zip(ol, nl)) if a != b]
        for i in diff:  # every differing line is one of the four bullets
            self.assertRegex(ol[i], r"^- (command|exit|mechanical state|diagnostic): ")
        self.assertIn("- narrative: keep me  \n", new)  # trailing spaces kept
        self.assertIn(NOTE, new)
        self.assertTrue(new.endswith("- 2026-10-13 earlier lane note\n"))

    def test_conventions(self):
        new, *_ = vr.rebaseline_text(sample(), outcomes())
        self.assertIn("- command: `dune exec cabol -- parse <artifact>` (executed via _build/install/default/bin/cabol)\n", new)
        self.assertIn(f"- diagnostic: Successfully parsed: {UDIR}/CU-900-demo.cabol | Contract: DEMO\n", new)
        self.assertIn(f"- diagnostic: cardalog check: E: {UDIR}/CU-900-demo.clog:3:4: bad\n", new)  # abs prefix stripped, first line
        self.assertIn("- mechanical state: parsed-clean (controller re-gate 2026-09-30)\n", new)  # matching suffix kept
        self.assertIn("- mechanical state: parsed-clean\n", new)  # changed state written bare

    def test_embedded_controller_note_survives(self):
        old = sample()
        new, *_ = vr.rebaseline_text(old, {"pascard": vr.run_outcome(fake_route(GOOD), "pascard", "x")})
        self.assertIn("\n" + NOTE + "\n## adabasic", new)

    def test_malformed_block_is_skipped_and_reported(self):
        bad = sample().replace("- exit: 1\n- mechanical state: parse-rejected-route-prelock\n- diagnostic: old\n",
                               "- mechanical state: x\n- exit: 1\n- diagnostic: old\n", 1)
        new, changed, skipped, _ = vr.rebaseline_text(bad, outcomes())
        self.assertIn("adabasic", skipped)
        self.assertIn("- diagnostic: old\n", new)
        self.assertIn("cabol", changed)  # other blocks still handled

    def test_wrapped_bullet_and_missing_block_are_skipped(self):
        wrapped = sample().replace("- diagnostic: karda vector: empty\n", "- diagnostic: karda vector: empty\n  more\n")
        _, _, skipped, _ = vr.rebaseline_text(wrapped, outcomes())
        self.assertIn("karda", skipped)
        _, _, skipped, _ = vr.rebaseline_text(HEAD, outcomes())
        self.assertEqual(set(skipped), set(vr.LANGS))

    def test_note_bullet_directly_after_block_is_not_a_continuation(self):
        txt = sample().replace("- diagnostic: karda vector: empty\n", "- diagnostic: karda vector: empty\n- controller r1 gate fix: x\n")
        new, changed, skipped, _ = vr.rebaseline_text(txt, outcomes())
        self.assertNotIn("karda", skipped)
        self.assertIn("- controller r1 gate fix: x\n", new)

    def test_locked_check_block_kept(self):
        txt = (HEAD + "## cardalog\n\n- command: `dune exec cardalog -- check <artifact>` (executed via x)\n- exit: 0\n"
               "- mechanical state: accepted-locked-check (locked module surface)\n- manifest: entry e/1, clauses 6\n")
        o = {"cardalog": vr.Outcome(0, "m")}
        new, changed, skipped, kept = vr.rebaseline_text(txt, o)
        self.assertEqual((new, kept, changed, skipped), (txt, ["cardalog"], {}, {}))
        _, _, skipped, _ = vr.rebaseline_text(txt, {"cardalog": vr.Outcome(1, "m")})
        self.assertIn("cardalog", skipped)

    def test_crlf_line_endings_preserved(self):
        old = sample().replace("\n", "\r\n")
        new, changed, _, _ = vr.rebaseline_text(old, outcomes())
        self.assertNotIn("\n", new.replace("\r\n", ""))
        self.assertIn("cabol", changed)

    def test_provenance_append_and_extend(self):
        t = vr.add_provenance("# V\n\n## cabol\n", ["cabol", "karda"], "2026-10-13")
        self.assertIn("\n## RC N-1 provenance\n\n- 2026-10-13 (lane RC, residual-closure RC N-1)", t)
        self.assertIn("cabol, karda blocks", t)
        t2 = vr.add_provenance(t, ["pascard"], "2026-10-14")
        self.assertEqual(t2.count(vr.PROV_HEADING), 1)
        self.assertEqual(t2.count("- 2026-10-1"), 2)


class OnDisk(unittest.TestCase):
    def setUp(self):
        self._td = tempfile.TemporaryDirectory()
        self.root = Path(self._td.name)
        d = self.root / UDIR
        d.mkdir(parents=True)
        rows = []
        for lang in vr.LANGS:
            (d / f"CU-900-demo.{EXT[lang]}").write_text("x")
            ok = GOOD[lang][0] == 0
            rows.append({"artifact": f"{UDIR}/CU-900-demo.{EXT[lang]}", "language": lang,
                         "parse_exit": GOOD[lang][0],
                         "parse_state": vr.CLEAN if ok else vr.PRELOCK, "unit_id": UNIT})
        self.ledger = self.root / "coverage.jsonl"
        self.write_ledger(rows)
        self.v = d / "VERIFICATION.md"
        self.v.write_text(sample())
        self.rows = rows

    def tearDown(self):
        self._td.cleanup()

    def write_ledger(self, rows):
        self.ledger.write_text("".join(json.dumps(r) + "\n" for r in rows))

    def run_tool(self, table, *extra):
        # patch the real route with the fake one
        orig = vr.make_route
        vr.make_route = lambda root, bindir: fake_route(table)
        try:
            return vr.main(["--root", str(self.root), "--ledger", str(self.ledger), "--bindir", "x", *extra])
        finally:
            vr.make_route = orig

    def test_check_mode_writes_nothing_and_exits_nonzero(self):
        before = self.v.read_bytes()
        self.assertEqual(self.run_tool(GOOD), 1)
        self.assertEqual(self.v.read_bytes(), before)

    def test_apply_requires_yes(self):
        self.assertEqual(self.run_tool(GOOD, "--apply"), 2)

    def test_apply_is_idempotent(self):
        self.assertEqual(self.run_tool(GOOD, "--apply", "--yes", "--date", "2026-10-13"), 0)
        once = self.v.read_bytes()
        self.assertIn(b"## RC N-1 provenance", once)
        self.assertEqual(self.run_tool(GOOD, "--apply", "--yes", "--date", "2026-10-14"), 0)
        self.assertEqual(self.v.read_bytes(), once)
        self.assertEqual(self.run_tool(GOOD), 0)  # check mode is now clean
        self.assertEqual(list(self.v.parent.glob("*.tmp")), [])

    def test_ledger_mismatch_reported_not_rewritten(self):
        self.rows[0]["parse_exit"], self.rows[0]["parse_state"] = 1, vr.PRELOCK  # cabol: ledger says rejected
        self.write_ledger(self.rows)
        self.assertEqual(self.run_tool(GOOD, "--apply", "--yes"), 1)
        text = self.v.read_text()
        self.assertIn(OLD_DIAG, text)  # cabol block untouched
        self.assertIn("- diagnostic: karda vector: empty\n", text)
        self.assertNotIn("cabol,", text.split(vr.PROV_HEADING)[1])  # not named in provenance
        self.assertIn("pascard", text.split(vr.PROV_HEADING)[1])

    def test_route_error_is_operational(self):
        def boom(root, bindir):
            def r(lang, art):
                raise vr.RouteError("missing binary")
            return r
        orig = vr.make_route
        vr.make_route = boom
        try:
            self.assertEqual(vr.main(["--root", str(self.root), "--ledger", str(self.ledger), "--bindir", "x"]), 2)
        finally:
            vr.make_route = orig


if __name__ == "__main__":
    unittest.main()
