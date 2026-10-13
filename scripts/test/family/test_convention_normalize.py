#!/usr/bin/env python3
"""Unit tests for the H-3 apply path of convention_normalize.py (synthetic files, fake route)."""

import hashlib
import json
import os
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import convention_normalize as cn  # noqa: E402
import verification_rebaseline as vr  # noqa: E402

UDIR = "examples/corpus-idiomatic/cardano-2026-08-29/CU-901-demo"
LEDG = "corpus-idiomatic/cardano-2026-08-29"
CABOL = ("      * unit-id: CU-901\n      * purpose: minting+spending\n      * date: 2026-09-22\n"
         "      * lane: w1-cu-0901-cabol\n      * reviewer: queued\n"
         "       IDENTIFICATION DIVISION.\n      * purpose: x+y\n      * lane: w1-cu-0901-cabol\n")
KARDA = "/ unit-id: CU-901\n/ lane: w1-cu-901-karda\n/ purpose: spending\nbody\r\n"
# CU-005 style: unprefixed fields inside the leading (** comment
PAS_A = ("(**\n   unit-id: CU-901\n   purpose: spending\n   date: 2026-09-22\n"
         "   lane: pilot-cu-0901-pascard\n   reviewer: queued\n\n   prose here\n*)\n\n"
         "program P;\n(* lane: pilot-cu-0901-pascard *)\n")
# CU-017 style: prose first, key block later (beyond 25 lines), `*)` on the reviewer line,
# and field-shaped prose that is not part of the key block
PAS_B = ("(** Family CU-901 escrow:\n" + "".join(f"    prose line {i}\n" for i in range(30))
         + "    Purpose: a+b in prose\n    lane: not-the-key-block-1\n\n"
         "    unit-id: CU-901\n    purpose: minting+rewarding+spending (three validators)\n"
         "    date: 2026-09-22\n    lane: pilot-cu-0901-pascard\n    reviewer: queued *)\n\n"
         "program P;\n")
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
        new, ch, problem, left = cn.rewrite_header(CABOL, "cabol", "w1-cu-901-cabol")
        self.assertIsNone(problem)
        self.assertEqual([c[0] for c in ch], ["purpose", "lane"])
        self.assertIn("* purpose: minting/spending\n", new)
        self.assertIn("* lane: w1-cu-901-cabol\n", new)
        old_l, new_l = CABOL.splitlines(True), new.splitlines(True)
        # R4 negative: the header-shaped comment after IDENTIFICATION DIVISION is body, not header
        self.assertEqual([i for i, (a, b) in enumerate(zip(old_l, new_l)) if a != b], [1, 3])
        self.assertIn("      * purpose: x+y\n      * lane: w1-cu-0901-cabol\n", new)

    def test_pascard_unprefixed_fields_inside_leading_comment(self):  # R4
        new, ch, problem, _ = cn.rewrite_header(PAS_A, "pascard", "pilot-cu-901-pascard")
        self.assertEqual(ch, [("lane", "pilot-cu-0901-pascard", "pilot-cu-901-pascard")])
        self.assertIn("   lane: pilot-cu-901-pascard\n", new)
        self.assertTrue(new.endswith("(* lane: pilot-cu-0901-pascard *)\n"))  # body comment untouched

    def test_pascard_key_block_after_prose_and_beyond_25_lines(self):  # R4/R5
        new, ch, problem, left = cn.rewrite_header(PAS_B, "pascard", "pilot-cu-901-pascard")
        self.assertIsNone(problem)
        self.assertEqual([c[0] for c in ch], ["purpose", "lane"])
        self.assertIn("    purpose: minting/rewarding/spending (three validators)\n", new)
        self.assertIn("    Purpose: a+b in prose\n    lane: not-the-key-block-1\n", new)
        self.assertIn("    reviewer: queued *)\n", new)

    def test_ambiguous_or_broken_headers_are_reported_not_rewritten(self):  # R4
        dup = "/ unit-id: x\n/ lane: a\n/ lane: b\n"
        self.assertEqual(cn.rewrite_header(dup, "karda", "c")[2:], ("ambiguous header: differing 'lane:' fields in the key block / trailer stanza", []))
        self.assertIn("not terminated", cn.rewrite_header("(* unit-id: x\n lane: a\n", "pascard", "a")[2])
        self.assertIn("no 'unit-id:'", cn.rewrite_header("/ lane: a\n/ purpose: a+b\n", "karda", "a")[2])
        self.assertEqual(cn.rewrite_header("program P;\n", "pascard", "a")[1:3], ([], None))  # no header at all

    # R4 round 2: real header shapes (CU-171 CardaLog, CU-176 AdaBasic, CU-162 PasCard)
    CU171 = ("% unit-id: CU-171-x\n% corpus-row: CC-0171\n% source-sha256: d0df\n"
             "%   (recomputed with shasum -a 256 this session; matches the work order)\n"
             "% license: Apache-2.0\n% purpose: spending\n% base-commit: 2c27\n% date: 2026-09-30\n"
             "% lane: w6-cu-0171-cardalog\n% reviewer: queued (pending)\n%\n"
             "% Prose.\n% purpose: spending - an explanatory paragraph, not a field\n\n:- module(m, []).\n")
    CU176 = ("' unit-id: CU-176-x\n' license: Apache-2.0\n' purpose: spending (the Marlowe input-application boundary;\n"
             "' the test's Withdraw redemptions spend a second PlutusV2\n' both outside this stand-in, recorded gaps)\n"
             "' base-commit: 2c27\n' date: 2026-09-30\n' lane: w6-cu-0176-adabasic\n' reviewer: queued\n\n"
             "' lane: prose after the block\nCONTRACT X\n")
    CU162 = ("(**\n   unit-id: CU-162-x\n   purpose: proposing (the source matches PProposingScript)\n"
             "   date: 2026-09-29\n   lane: w5-cu-0162-pascard\n   reviewer: queued\n\n   Family prose.\n\n"
             "   date: 2026-09-29\n   lane: w5-cu-0162-pascard\n   reviewer: queued (pending) *)\n\nprogram P;\n")

    def test_fields_after_continuation_lines_are_found(self):
        f, problem = cn.find_header(self.CU171.splitlines(), "cardalog")
        self.assertIsNone(problem)
        self.assertEqual([(k, i) for k, _, i, _ in f if k in ("purpose", "lane")], [("purpose", 5), ("lane", 8)])
        f, _ = cn.find_header(self.CU176.splitlines(), "adabasic")
        self.assertEqual([(k, i) for k, _, i, _ in f if k in ("purpose", "lane")], [("purpose", 2), ("lane", 7)])
        # a padded lane after the continuation is rewritten; the explanatory paragraph is not
        new, ch, problem, _ = cn.rewrite_header(self.CU171, "cardalog", "w6-cu-171-cardalog")
        self.assertEqual(ch, [("lane", "w6-cu-0171-cardalog", "w6-cu-171-cardalog")])
        self.assertIn("% purpose: spending - an explanatory paragraph, not a field\n", new)
        new, ch, _, _ = cn.rewrite_header(self.CU176, "adabasic", "w6-cu-176-adabasic")
        self.assertEqual([c[0] for c in ch], ["lane"])
        self.assertIn("' lane: prose after the block\n", new)

    def test_repeated_trailer_stanza_is_identified_and_kept_consistent(self):
        f, problem = cn.find_header(self.CU162.splitlines(), "pascard")
        self.assertIsNone(problem)
        self.assertEqual([i for k, _, i, _ in f if k == "lane"], [4, 10])
        new, ch, _, _ = cn.rewrite_header(self.CU162, "pascard", "w5-cu-162-pascard")
        self.assertEqual(len(ch), 2)
        self.assertEqual(new.count("lane: w5-cu-162-pascard"), 2)
        differing = self.CU162.replace("   lane: w5-cu-0162-pascard\n   reviewer: queued (pending)", "   lane: other\n   reviewer: queued (pending)")
        self.assertIn("differing 'lane:'", cn.rewrite_header(differing, "pascard", "x")[2])

    def test_purpose_prose_is_never_changed(self):  # R5
        prose = [
            "mixed (spending x2 + minting x2; built as spending)",
            "mixed (spending x3 + minting x3; built as spending)",
            "spending/minting/rewarding (pool is a spend+mint dual-purpose validator and manage is a withdraw-zero rewarding stake script)",
            "certifying/rewarding (dual-purpose source validator \u2014 certifying publish + rewarding withdraw; both)",
            "minting + spending",
        ]
        for v in prose:
            self.assertIsNone(cn.normalize_purpose(v), v)
            new, ch, _, left = cn.rewrite_header(f"/ unit-id: x\n/ purpose: {v}\n", "karda", "")
            self.assertEqual((ch, left), ([], [v]), v)
        self.assertEqual(cn.normalize_purpose("minting+rewarding+spending (a + b)"), "minting/rewarding/spending (a + b)")
        self.assertEqual(cn.normalize_purpose("spending+withdrawal"), "spending/withdrawal")
        self.assertIsNone(cn.normalize_purpose("spending/minting (dual-purpose)"))

    def test_rewrite_header_keeps_crlf_and_ignores_matching_and_nonpadding_lanes(self):
        t = "% unit-id: x\r\n% lane: w1-cu-901-x\r\n% purpose: a/b\r\nrest\r\n"
        self.assertEqual(cn.rewrite_header(t, "cardalog", "w1-cu-901-x"), (t, [], None, []))
        t2 = "% unit-id: x\r\n% lane: pilot-x\r\n% purpose: spending+minting\r\n"
        new, ch, _, _ = cn.rewrite_header(t2, "cardalog", "wave-y")  # form drift: lane untouched
        self.assertEqual(new, "% unit-id: x\r\n% lane: pilot-x\r\n% purpose: spending/minting\r\n")
        self.assertEqual([c[0] for c in ch], ["purpose"])

    def test_ledger_digest_update_is_surgical(self):
        rows = [
            {"artifact": "a.cabol", "artifact_sha256": "0" * 64, "z": 1, "language": "cabol"},
            {"artifact": "b.karda", "artifact_sha256": "1" * 64, "language": "karda"},
        ]
        text = '{"artifact": "a.cabol",  "artifact_sha256": "%s", "z": 1, "language": "cabol"}\r\n\r\n%s\r\n' % (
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
        self.root = Path(self._td.name).resolve()
        d = self.root / UDIR
        d.mkdir(parents=True)
        (d / "CU-901-demo.cabol").write_bytes(CABOL.encode())
        (d / "CU-901-demo.karda").write_bytes(KARDA.encode())  # CRLF line must survive
        (d / "CU-901-demo.pascard").write_bytes(PAS_A.encode())
        (d / "VERIFICATION.md").write_bytes(b"# V\r\n\r\n## cabol\r\n\r\n- command: x\r\n")
        (self.root / LEDG).mkdir(parents=True)
        rows = []
        for ext, lang, lane, txt in (("cabol", "cabol", "w1-cu-901-cabol", CABOL), ("karda", "karda", "w1-cu-901-karda", KARDA),
                                     ("pascard", "pascard", "pilot-cu-901-pascard", PAS_A)):
            rows.append({"artifact": f"{UDIR}/CU-901-demo.{ext}", "artifact_sha256": hashlib.sha256(txt.encode()).hexdigest(),
                         "language": lang, "lane": lane, "date": "2026-09-22"})
        rows.append({"artifact": f"{UDIR}/OTHER.karda", "artifact_sha256": "e" * 64, "language": "karda", "lane": "x"})
        (self.root / UDIR / "OTHER.karda").write_text("/ unit-id: x\n/ lane: x\n")
        self.rows = rows
        self.ledger = self.root / LEDG / "coverage.jsonl"
        self.write_ledger()
        (self.root / LEDG / "catalogue-map.jsonl").write_bytes(
            b'{"contract_id": "CC-0165", "wave": "W1-candidate"}\r\n{"contract_id": "CC-0237", "wave": "W1"}\r\n')
        (self.root / LEDG / "dispositions.jsonl").write_text('{"contract_id": "CC-0165", "wave": "W7"}\n{"contract_id": "CC-0237"}\n')
        self.bin = self.root / "bin"
        self.bin.mkdir()
        for l in ("cabol", "karda", "pascard"):
            (self.bin / l).write_text("")
        self.calls = []

    def write_ledger(self, newline="\r\n"):
        self.ledger.write_bytes("".join(json.dumps(r) + newline for r in self.rows).encode())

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
        return {str(p): p.read_bytes() for p in sorted(self.root.rglob("*")) if p.is_file() and not p.is_symlink()}

    def test_dry_run_writes_nothing(self):
        before = self.snapshot()
        self.assertEqual(self.run_tool(), 0)
        self.assertEqual(self.snapshot(), before)

    def test_apply_updates_files_ledger_note_and_is_idempotent(self):
        before = self.snapshot()
        self.assertEqual(self.run_tool("--apply", "--yes"), 0)
        cabol = (self.root / UDIR / "CU-901-demo.cabol").read_text()
        self.assertIn("minting/spending", cabol)
        self.assertIn("lane: pilot-cu-901-pascard", (self.root / UDIR / "CU-901-demo.pascard").read_text())  # R4
        self.assertEqual((self.root / UDIR / "CU-901-demo.karda").read_bytes(), KARDA.encode())
        rows = [json.loads(l) for l in self.ledger.read_text().splitlines()]
        self.assertEqual(rows[0]["artifact_sha256"], sha(cabol))
        # R6: untouched ledger lines keep their CRLF; the whole ledger is still CRLF
        raw = self.ledger.read_bytes()
        self.assertNotIn(b"\n", raw.replace(b"\r\n", b""))
        self.assertEqual(raw.split(b"\r\n")[1], before[str(self.ledger)].split(b"\r\n")[1])
        v = (self.root / UDIR / "VERIFICATION.md").read_bytes().decode()
        self.assertTrue(v.startswith("# V\r\n\r\n## cabol\r\n\r\n- command: x\r\n"))
        self.assertIn("## RC H-3 provenance\r\n\r\n- 2026-10-13 (lane RC, residual-closure RC H-3)", v)
        self.assertNotIn("\n", v.replace("\r\n", ""))
        self.assertIn("purpose `minting+spending` -> `minting/spending`", v)
        cat = (self.root / LEDG / "catalogue-map.jsonl").read_bytes()
        self.assertIn(b'"wave": "W7"}\r\n', cat)
        self.assertIn(b'"contract_id": "CC-0237", "wave": "W1"}\r\n', cat)  # no dispositions wave: left alone
        after = self.snapshot()
        self.assertEqual(self.run_tool("--apply", "--yes"), 0)
        self.assertEqual(self.snapshot(), after)  # second apply changes nothing
        self.assertFalse([p for p in after if p.endswith((".tmp", ".stage"))])

    def test_route_change_aborts_and_restores(self):
        def factory(root, bindir):
            def route(lang, rel):
                text = (Path(root) / rel).read_text()
                return (1 if "minting/spending" in text and Path(root).resolve() == self.root else 0), "d", ""
            return route
        before = self.snapshot()
        # pre-flight sees a temp root (passes); the in-place guard sees the changed result.
        self.assertEqual(self.run_tool("--apply", "--yes", factory=factory), 2)
        self.assertEqual(self.snapshot(), before)  # artifacts, ledger, catalogue and notes all restored

    def test_failure_in_ledger_catalogue_or_note_phase_rolls_back_everything(self):  # R1
        for nth in (2, 3, 4, 5):  # 2 artifacts, then ledger, catalogue, note
            before = self.snapshot()
            real, calls = os.replace, []

            def flaky(a, b, calls=calls, nth=nth):
                calls.append(b)
                if len(calls) == nth:
                    raise OSError("injected")
                return real(a, b)
            os.replace = flaky
            try:
                rc = self.run_tool("--apply", "--yes")
            finally:
                os.replace = real
            self.assertEqual(rc, 2, nth)
            self.assertEqual(self.snapshot(), before, nth)

    def test_preflight_difference_beyond_400_chars_aborts(self):  # R7
        def factory(root, bindir):
            def route(lang, rel):
                return 0, "x" * 500 + ("B" if "minting/spending" in (Path(root) / rel).read_text() else "A"), ""
            return route
        before = self.snapshot()
        self.assertEqual(self.run_tool("--apply", "--yes", factory=factory), 2)
        self.assertEqual(self.snapshot(), before)

    def test_cardalog_manifest_source_fields_are_excluded_from_the_guard(self):  # R7
        def route(lang, rel):
            return 0, json.dumps({"source_bytes": len(rel), "source_fingerprint": rel, "entry": "e"}), ""
        a = cn.route_signature(route, "cardalog", "one")
        b = cn.route_signature(route, "cardalog", "three")
        self.assertEqual(a, b)

    def test_apply_requires_yes(self):
        self.assertEqual(self.run_tool("--apply"), 2)

    def test_temp_symlink_is_never_followed(self):  # R2
        target = self.root / "locked.cabol"
        target.write_text("LOCKED")
        for name in ("CU-901-demo.cabol.tmp", "VERIFICATION.md.tmp", "coverage.jsonl.tmp", "catalogue-map.jsonl.tmp"):
            d = self.root / (LEDG if "jsonl" in name else UDIR)
            (d / name).symlink_to(target)
        self.assertEqual(self.run_tool("--apply", "--yes"), 0)
        self.assertEqual(target.read_text(), "LOCKED")
        self.assertIn("minting/spending", (self.root / UDIR / "CU-901-demo.cabol").read_text())
        self.assertFalse((self.root / UDIR / "CU-901-demo.cabol").is_symlink())

    def test_bad_ledger_paths_are_operational_errors_and_dry_run_preserves_bytes(self):  # R3
        outside = self.root / "outside.cabol"
        outside.write_bytes(CABOL.encode())
        good = self.rows[0]["artifact"]
        for bad in (str(outside), "../" + good, good.replace("CU-901-demo/", "CU-901-demo/../CU-901-demo/"),
                    "test/family/locked_fc01/family_vesting_claim.cabol"):
            self.rows[0]["artifact"] = bad
            self.write_ledger()
            before = self.snapshot()
            for extra in ((), ("--apply", "--yes")):
                self.assertEqual(self.run_tool(*extra), 2, bad)
                self.assertEqual(self.snapshot(), before, bad)
        self.rows[0]["artifact"] = good
        self.write_ledger()
        link = self.root / "examples/corpus-idiomatic/cardano-2026-08-29/CU-902-link"
        link.symlink_to(self.root / UDIR)
        self.rows[0]["artifact"] = f"{link.relative_to(self.root)}/CU-901-demo.cabol"
        self.write_ledger()
        self.assertEqual(self.run_tool(), 2)

    def test_missing_artifact_is_an_error_in_dry_run_and_apply(self):  # R8
        os.unlink(self.root / UDIR / "CU-901-demo.karda")
        before = self.snapshot()
        for extra in ((), ("--apply", "--yes")):
            self.assertEqual(self.run_tool(*extra), 2)
            self.assertEqual(self.snapshot(), before)

    def test_invalid_utf8_artifact_is_an_error_and_nothing_is_written(self):  # R8
        (self.root / UDIR / "OTHER.karda").write_bytes(b"/ unit-id: x\n/ lane: \xff\xfe\n")
        before = self.snapshot()
        for extra in ((), ("--apply", "--yes")):
            self.assertEqual(self.run_tool(*extra), 2)
            self.assertEqual(self.snapshot(), before)

    def test_ambiguous_header_is_reported_and_skipped(self):  # R4
        (self.root / UDIR / "OTHER.karda").write_text("/ unit-id: x\n/ lane: a\n/ lane: b\n")
        self.assertEqual(self.run_tool(), 1)


if __name__ == "__main__":
    unittest.main()
