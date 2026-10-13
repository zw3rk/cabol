#!/usr/bin/env python3
"""Unit tests for the H-3 apply path of convention_normalize.py (synthetic files, fake route)."""

import hashlib
import json
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import convention_normalize as cn  # noqa: E402
import verification_rebaseline as vr  # noqa: E402

UDIR = "examples/corpus-idiomatic/cardano-2026-08-29/CU-901-demo"
LEDG = "corpus-idiomatic/cardano-2026-08-29"
CABOL = ("* unit-id: CU-901\n* purpose: minting+spending\n* date: 2026-09-22\n* lane: w1-cu-0901-cabol\n"
         "IDENTIFICATION DIVISION.\n* lane: not a header line below the block? (still scanned, see below)\n")
KARDA = "/ unit-id: CU-901\n/ lane: w1-cu-901-karda\n/ purpose: spending\nbody\r\n"
sha = lambda s: hashlib.sha256(s.encode()).hexdigest()


def fake_route_factory(calls):
    def factory(root, bindir):
        def route(lang, rel):
            text = (Path(root) / rel).read_text()
            calls.append((lang, rel))
            return 0, f"ok {len(text.splitlines())} lines\n", ""
        return route
    return factory


class Units(unittest.TestCase):
    def test_rewrite_header_only_touches_value_spans(self):
        new, ch = cn.rewrite_header(CABOL, "cabol", "w1-cu-901-cabol")
        self.assertEqual([c[0] for c in ch], ["purpose", "lane"])
        self.assertIn("* purpose: minting/spending\n", new)
        self.assertIn("* lane: w1-cu-901-cabol\n", new)
        old_l, new_l = CABOL.splitlines(True), new.splitlines(True)
        self.assertEqual([i for i, (a, b) in enumerate(zip(old_l, new_l)) if a != b], [1, 3])

    def test_rewrite_header_keeps_crlf_and_ignores_matching_and_nonpadding_lanes(self):
        t = "% lane: w1-cu-901-x\r\n% purpose: a/b\r\nrest\r\n"
        self.assertEqual(cn.rewrite_header(t, "cardalog", "w1-cu-901-x"), (t, []))
        t2 = "% lane: pilot-x\r\n% purpose: a+b\r\n"
        new, ch = cn.rewrite_header(t2, "cardalog", "wave-y")  # form drift: lane untouched
        self.assertEqual(new, "% lane: pilot-x\r\n% purpose: a/b\r\n")
        self.assertEqual([c[0] for c in ch], ["purpose"])

    def test_ledger_digest_update_is_surgical(self):
        rows = [
            {"artifact": "a.cabol", "artifact_sha256": "0" * 64, "z": 1, "language": "cabol"},
            {"artifact": "b.karda", "artifact_sha256": "1" * 64, "language": "karda"},
        ]
        text = '{"artifact": "a.cabol",  "artifact_sha256": "%s", "z": 1, "language": "cabol"}\n\n%s\n' % (
            "0" * 64, json.dumps(rows[1], separators=(",", ":")).replace('"artifact_sha256":', '"artifact_sha256": ', 1))
        new = cn.update_ledger_text(text, {"a.cabol": ("0" * 64, "f" * 64)})
        self.assertEqual(new, text.replace("0" * 64, "f" * 64))
        with self.assertRaises(ValueError):
            cn.update_ledger_text(text, {"a.cabol": ("9" * 64, "f" * 64)})  # pin is not what the plan saw
        with self.assertRaises(ValueError):
            cn.update_ledger_text(text, {"nope": ("0" * 64, "f" * 64)})

    def test_catalogue_plan_and_update(self):
        m = ('{"contract_id": "CC-0165", "wave": "W1-candidate", "unit_id": "u"}\n'
             '{"contract_id": "CC-0237", "wave": "W1"}\n{"contract_id": "CC-0001", "wave": "W2"}\n')
        d = '{"contract_id": "CC-0165", "wave": "W7"}\n{"contract_id": "CC-0237"}\n'
        plan = cn.plan_catalogue(m, d)
        self.assertEqual(plan, [("CC-0165", "W1-candidate", "W7"), ("CC-0237", "W1", None)])
        new = cn.update_catalogue_text(m, {"CC-0165": ("W1-candidate", "W7")})
        self.assertEqual(new, m.replace("W1-candidate", "W7"))


class OnDisk(unittest.TestCase):
    def setUp(self):
        self._td = tempfile.TemporaryDirectory()
        self.root = Path(self._td.name)
        d = self.root / UDIR
        d.mkdir(parents=True)
        (d / "CU-901-demo.cabol").write_text(CABOL, newline="")
        (d / "CU-901-demo.karda").write_bytes(KARDA.encode())  # CRLF line must survive
        (d / "VERIFICATION.md").write_text("# V\n\n## cabol\n\n- command: x\n")
        (self.root / LEDG).mkdir(parents=True)
        rows = []
        for ext, lang, lane, txt in (("cabol", "cabol", "w1-cu-901-cabol", CABOL), ("karda", "karda", "w1-cu-901-karda", KARDA)):
            rows.append({"artifact": f"{UDIR}/CU-901-demo.{ext}", "artifact_sha256": hashlib.sha256(txt.encode()).hexdigest(),
                         "language": lang, "lane": lane, "date": "2026-09-22"})
        rows.append({"artifact": f"{UDIR}/OTHER.karda", "artifact_sha256": "e" * 64, "language": "karda", "lane": "x"})
        (self.root / UDIR / "OTHER.karda").write_text("/ lane: x\n")
        self.ledger = self.root / LEDG / "coverage.jsonl"
        self.ledger.write_text("".join(json.dumps(r) + "\n" for r in rows))
        (self.root / LEDG / "catalogue-map.jsonl").write_text(
            '{"contract_id": "CC-0165", "wave": "W1-candidate"}\n{"contract_id": "CC-0237", "wave": "W1"}\n')
        (self.root / LEDG / "dispositions.jsonl").write_text('{"contract_id": "CC-0165", "wave": "W7"}\n{"contract_id": "CC-0237"}\n')
        self.bin = self.root / "bin"
        self.bin.mkdir()
        for l in ("cabol", "karda"):
            (self.bin / l).write_text("")
        self.calls = []

    def tearDown(self):
        self._td.cleanup()

    def run_tool(self, *extra, factory=None):
        orig = vr.make_route
        vr.make_route = factory or fake_route_factory(self.calls)
        try:
            return cn.main(["--root", str(self.root), "--bindir", str(self.bin), "--date", "2026-10-13", *extra])
        finally:
            vr.make_route = orig

    def snapshot(self):
        return {str(p): p.read_bytes() for p in sorted(self.root.rglob("*")) if p.is_file()}

    def test_dry_run_writes_nothing(self):
        before = self.snapshot()
        self.assertEqual(self.run_tool(), 0)
        self.assertEqual(self.snapshot(), before)

    def test_apply_updates_files_ledger_note_and_is_idempotent(self):
        before = self.snapshot()
        self.assertEqual(self.run_tool("--apply", "--yes"), 0)
        cabol = (self.root / UDIR / "CU-901-demo.cabol").read_text()
        self.assertIn("minting/spending", cabol)
        self.assertEqual((self.root / UDIR / "CU-901-demo.karda").read_bytes(), KARDA.encode())  # nothing to change there
        rows = [json.loads(l) for l in self.ledger.read_text().splitlines()]
        self.assertEqual(rows[0]["artifact_sha256"], sha(cabol))
        for r, old in zip(rows[1:], [json.loads(l) for l in before[str(self.ledger)].decode().splitlines()][1:]):
            self.assertEqual(r, old)
        # untouched ledger lines are byte-identical
        self.assertEqual(self.ledger.read_text().splitlines()[1:], before[str(self.ledger)].decode().splitlines()[1:])
        v = (self.root / UDIR / "VERIFICATION.md").read_text()
        self.assertTrue(v.startswith("# V\n\n## cabol\n\n- command: x\n"))
        self.assertIn("## RC H-3 provenance\n\n- 2026-10-13 (lane RC, residual-closure RC H-3)", v)
        self.assertIn("purpose `minting+spending` -> `minting/spending`", v)
        cat = (self.root / LEDG / "catalogue-map.jsonl").read_text()
        self.assertIn('"wave": "W7"', cat)
        self.assertIn('"contract_id": "CC-0237", "wave": "W1"', cat)  # no dispositions wave: left alone
        after = self.snapshot()
        self.assertEqual(self.run_tool("--apply", "--yes"), 0)
        self.assertEqual(self.snapshot(), after)  # second apply changes nothing
        self.assertFalse([p for p in after if p.endswith(".tmp")])

    def test_route_change_aborts_and_restores(self):

        def factory(root, bindir):
            def route(lang, rel):
                # identical for the temp-copy pre-flight, different after the real write
                text = (Path(root) / rel).read_text()
                return (1 if "minting/spending" in text and Path(root).resolve() == self.root.resolve() else 0), "d", ""
            return route
        before = self.snapshot()
        # pre-flight sees a temp root (passes); the in-place guard sees the changed result.
        rc = self.run_tool("--apply", "--yes", factory=factory)
        self.assertEqual(rc, 2)
        self.assertEqual(self.snapshot(), before)

    def test_preflight_difference_aborts_before_any_write(self):
        def factory(root, bindir):
            def route(lang, rel):
                return 0, (Path(root) / rel).read_text()[:40], ""
            return route
        before = self.snapshot()
        self.assertEqual(self.run_tool("--apply", "--yes", factory=factory), 2)
        self.assertEqual(self.snapshot(), before)

    def test_apply_requires_yes(self):
        self.assertEqual(self.run_tool("--apply"), 2)


if __name__ == "__main__":
    unittest.main()
