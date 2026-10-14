#!/usr/bin/env python3
"""Unit tests for the ruling-12 register collision renumber. No git required."""
import io
import os
import sys
import tempfile
import unittest

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import check_register_numbers as CK  # noqa: E402
import register_collision_renumber as R  # noqa: E402


REGISTER = (
    "lode/language-family/corpus-translation-2026-09-17/sections/cabol.md")


def register_text():
    return """# Synthetic

## W1

Applied verbatim from lane VC's REGISTER PROPOSAL (review-ACCEPTed).

**CBL-31 — Value probes are CALL spellings, not invented syntax.**
See CBL-31 probes.

## W2

Applied verbatim from lane MC's REGISTER PROPOSAL (review-ACCEPTed).

**CBL-31 — COMPUTE arithmetic: glyph and word.**
The CBL-31 arithmetic law.
**New rule CBL-31 — something else entirely.**

Controller note (recorded collision, 2026-10-13, not renumbered): the
register carries two entries numbered CBL-31: Value probes are CALL
spellings (lane VC, line 7); COMPUTE arithmetic
(lane MC, line 13). Cite them by title or lane, not by number alone.
"""


class Repo:
    def __init__(self, extra=None, reg=None):
        self.tmp = tempfile.TemporaryDirectory()
        self.root = self.tmp.name
        rel = REGISTER
        path = os.path.join(self.root, rel)
        os.makedirs(os.path.dirname(path))
        with open(path, "w", encoding="utf-8") as fh:
            fh.write(reg if reg is not None else register_text())
        self.extra = {}
        for name, text in (extra or {}).items():
            p = os.path.join(self.root, name)
            os.makedirs(os.path.dirname(p), exist_ok=True)
            with open(p, "w", encoding="utf-8") as fh:
                fh.write(text)
            self.extra[name] = p

    def close(self):
        self.tmp.cleanup()

    def read(self, rel=REGISTER):
        with open(os.path.join(self.root, rel), encoding="utf-8") as fh:
            return fh.read()

    def read_extra(self, rel):
        with open(self.extra[rel], encoding="utf-8") as fh:
            return fh.read()


def cabol_blame(_root, rel):
    """VC headings introduced by commit A; MC headings by commit B."""
    if os.path.basename(rel) != "cabol.md":
        return [("d" * 40, "docs: note")] * 40
    lines = []
    # 20 lines is enough; the synthetic register is shorter.
    for i in range(1, 40):
        if i <= 9:
            lines.append(("a" * 40, "gap-closure(w1-exit): apply the proposals"))
        else:
            lines.append(("b" * 40, "gap-closure(w2-exit): apply the proposals"))
    return lines


class Planted(unittest.TestCase):
    def setUp(self):
        self.repo = Repo()
        self.addCleanup(self.repo.close)

    def test_first_keeps_number_second_is_fresh_and_provenance(self):
        R.run(self.repo.root, True, blame_fn=cabol_blame, out=io.StringIO())
        text = self.repo.read()
        self.assertIn("**CBL-31 — Value probes are CALL spellings", text)
        self.assertIn("**CBL-32 — COMPUTE arithmetic: glyph and word.**", text)
        self.assertIn("renumbered from CBL-31 on 2026-10-14, ruling 12", text)
        self.assertIn("The CBL-32 arithmetic law.", text)
        self.assertIn("See CBL-31 probes.", text)
        # Lead-in that names no unique title stays put when the section
        # banner is MC, so it follows the MC entry.
        self.assertIn("**New rule CBL-32 — something else entirely.**", text)
        self.assertIn("numbered CBL-31:", text)
        self.assertNotIn("renumbered from CBL-32", text)
        self.assertEqual(text.count("renumbered from CBL-31"), 1)

    def test_dry_run_writes_nothing(self):
        before = self.repo.read()
        R.run(self.repo.root, False, blame_fn=cabol_blame, out=io.StringIO())
        self.assertEqual(before, self.repo.read())

    def test_second_apply_changes_nothing(self):
        R.run(self.repo.root, True, blame_fn=cabol_blame, out=io.StringIO())
        snap = self.repo.read()
        R.run(self.repo.root, True, blame_fn=cabol_blame, out=io.StringIO())
        self.assertEqual(snap, self.repo.read())

    def test_provenance_is_not_rewritten_again(self):
        R.run(self.repo.root, True, blame_fn=cabol_blame, out=io.StringIO())
        text = self.repo.read()
        self.assertEqual(text.count("renumbered from CBL-31 on 2026-10-14, ruling 12"), 1)
        self.assertIn("from CBL-31 on 2026-10-14", text)


class Attribution(unittest.TestCase):
    def test_blame_subject_lane_decides(self):
        repo = Repo({"notes/cite.md": "see CBL-31 in the report\n"})
        self.addCleanup(repo.close)

        def blame(_root, rel):
            if os.path.basename(rel) == "cabol.md":
                return cabol_blame(_root, rel)
            return [("c" * 40, "gap-closure(M-C): lane report — arithmetic")] * 5

        R.run(repo.root, True, blame_fn=blame, out=io.StringIO())
        self.assertEqual(
            repo.read_extra("notes/cite.md"),
            "see CBL-32 in the report\n")

    def test_same_commit_as_the_only_introduced_entry(self):
        repo = Repo({"notes/cite.md": "added with the first entry CBL-31\n"})
        self.addCleanup(repo.close)

        def blame(_root, rel):
            if os.path.basename(rel) == "cabol.md":
                return cabol_blame(_root, rel)
            # Commit A introduced only the VC heading.
            return [("a" * 40, "gap-closure(w1-exit): apply the proposals")] * 5

        result = R.run(repo.root, True, blame_fn=blame, out=io.StringIO())
        # w1-exit names no lane, so the commit alone does not decide.
        self.assertEqual(
            repo.read_extra("notes/cite.md"),
            "added with the first entry CBL-31\n")
        cited = [o for o in result["occs"] if o["rel"].endswith("cite.md")]
        self.assertEqual(len(cited), 1)
        self.assertIsNone(cited[0]["entry"])

    def test_undecidable_is_left_and_reported(self):
        repo = Repo({"notes/cite.md": "see CBL-31 please\n"})
        self.addCleanup(repo.close)

        def blame(_root, rel):
            if os.path.basename(rel) == "cabol.md":
                return cabol_blame(_root, rel)
            return [("e" * 40, "docs: a note with no lane")] * 5

        import io
        buf = io.StringIO()
        result = R.run(repo.root, True, blame_fn=blame, out=buf)
        self.assertEqual(
            repo.read_extra("notes/cite.md"),
            "see CBL-31 please\n")
        und = [o for o in result["occs"] if not o["entry"] and o["rel"].endswith("cite.md")]
        self.assertEqual(len(und), 1)
        self.assertIn("UNDECIDABLE", buf.getvalue())
        self.assertGreaterEqual(len(und[0]["candidates"]), 2)

    def test_disagreement_is_undecidable(self):
        repo = Repo({"notes/cite.md": "Value probes are CALL spellings CBL-31\n"})
        self.addCleanup(repo.close)

        def blame(_root, rel):
            if os.path.basename(rel) == "cabol.md":
                return cabol_blame(_root, rel)
            # Subject names MC; the line names the VC title.
            return [("c" * 40, "gap-closure(M-C): lane report")] * 5

        result = R.run(repo.root, True, blame_fn=blame, out=io.StringIO())
        self.assertEqual(
            repo.read_extra("notes/cite.md"),
            "Value probes are CALL spellings CBL-31\n")
        und = [o for o in result["occs"] if o["rel"].endswith("cite.md")]
        self.assertTrue(und and und[0]["entry"] is None)
        self.assertIn("disagree", und[0]["evidence"])

    def test_id_boundary(self):
        repo = Repo({"notes/cite.md": "CBL-310 and XCBL-31 and CBL-31 arithmetic\n"})
        self.addCleanup(repo.close)

        def blame(_root, rel):
            if os.path.basename(rel) == "cabol.md":
                return cabol_blame(_root, rel)
            return [("c" * 40, "gap-closure(M-C): lane report")] * 5

        R.run(repo.root, True, blame_fn=blame, out=io.StringIO())
        self.assertEqual(
            repo.read_extra("notes/cite.md"),
            "CBL-310 and XCBL-31 and CBL-32 arithmetic\n")

    def test_lane_suffix_inside_a_word_is_not_a_lane(self):
        line = "positional value reads `value-of-nth` (CBL-31/32)"
        start = line.index("CBL-31")
        self.assertNotIn("DS", R.lanes_near(line, start, start + 6))
        line2 = "see the CBL-31 (M-C) note"
        start2 = line2.index("CBL-31")
        self.assertIn("MC", R.lanes_near(line2, start2, start2 + 6))

    def test_phrase_needs_a_long_word_next_to_the_number(self):
        self.assertFalse(R.phrase_accepted(("bound",), 0, 2))
        self.assertFalse(R.phrase_accepted(("is", "a"), 0, 5))
        self.assertFalse(R.phrase_accepted(("the", "context"), 0, 6))
        self.assertTrue(R.phrase_accepted(("strict",), 0, 2))
        self.assertTrue(R.phrase_accepted(("probes",), 0, 3))
        self.assertFalse(R.phrase_accepted(("probes",), 0, 4))
        self.assertTrue(R.phrase_accepted(("compute", "arithmetic"), 1, 5))

    def test_other_lanes_banner_blocks_the_subject(self):
        repo = Repo({"notes/cite.md": (
            "Applied verbatim from lane IP's REGISTER PROPOSAL "
            "(review-ACCEPTed).\n"
            "\n"
            "a new positive rule is inserted after CBL-31.\n")})
        self.addCleanup(repo.close)

        def blame(_root, rel):
            if os.path.basename(rel) == "cabol.md":
                return cabol_blame(_root, rel)
            return [("c" * 40, "gap-closure(M-C): lane report")] * 8

        result = R.run(repo.root, True, blame_fn=blame, out=io.StringIO())
        self.assertIn("after CBL-31.\n", repo.read_extra("notes/cite.md"))
        cited = [o for o in result["occs"] if o["rel"].endswith("cite.md")]
        self.assertEqual(len(cited), 1)
        self.assertIsNone(cited[0]["entry"])

    def test_nearby_lane_token_decides(self):
        repo = Repo({"notes/cite.md": "see the CBL-31 (M-C) note in the margin\n"})
        self.addCleanup(repo.close)

        def blame(_root, rel):
            if os.path.basename(rel) == "cabol.md":
                return cabol_blame(_root, rel)
            return [("e" * 40, "docs: a note with no lane")] * 5

        result = R.run(repo.root, True, blame_fn=blame, out=io.StringIO())
        self.assertEqual(
            repo.read_extra("notes/cite.md"),
            "see the CBL-32 (M-C) note in the margin\n")
        cited = [o for o in result["occs"] if o["rel"].endswith("cite.md")]
        self.assertEqual(cited[0]["entry"].lane, "MC")
        self.assertIn("nearby=MC", cited[0]["evidence"])

    def test_title_within_radius_decides_and_a_distant_title_does_not(self):
        near = "the COMPUTE arithmetic law is CBL-31 today\n"
        far = (
            "Value probes are CALL spellings and then many filler words "
            "sit here before the number CBL-31 stands alone\n")
        repo = Repo({"notes/cite.md": near + far})
        self.addCleanup(repo.close)

        def blame(_root, rel):
            if os.path.basename(rel) == "cabol.md":
                return cabol_blame(_root, rel)
            return [("e" * 40, "docs: a note with no lane")] * 5

        result = R.run(repo.root, True, blame_fn=blame, out=io.StringIO())
        self.assertEqual(
            repo.read_extra("notes/cite.md"),
            "the COMPUTE arithmetic law is CBL-32 today\n" + far)
        cited = [o for o in result["occs"] if o["rel"].endswith("cite.md")]
        self.assertEqual(len(cited), 2)
        self.assertEqual(cited[0]["entry"].lane, "MC")
        self.assertIsNone(cited[1]["entry"])
        self.assertIn("no evidence", cited[1]["evidence"])

    def test_another_lane_blocks_the_subject(self):
        repo = Repo({
            "notes/cite.md":
            "the register already carries a CBL-31 from another lane\n"})
        self.addCleanup(repo.close)

        def blame(_root, rel):
            if os.path.basename(rel) == "cabol.md":
                return cabol_blame(_root, rel)
            return [("c" * 40, "gap-closure(M-C): lane report")] * 5

        result = R.run(repo.root, True, blame_fn=blame, out=io.StringIO())
        self.assertEqual(
            repo.read_extra("notes/cite.md"),
            "the register already carries a CBL-31 from another lane\n")
        cited = [o for o in result["occs"] if o["rel"].endswith("cite.md")]
        self.assertEqual(len(cited), 1)
        self.assertIsNone(cited[0]["entry"])

    def test_later_heading_and_stage_end_the_section(self):
        reg = """# Synthetic

## W1

Applied verbatim from lane VC's REGISTER PROPOSAL (review-ACCEPTed).

**CBL-31 — Value probes are CALL spellings, not invented syntax.**
See CBL-31 probes.

## W2

Applied verbatim from lane MC's REGISTER PROPOSAL (review-ACCEPTed).

**CBL-31 — COMPUTE arithmetic: glyph and word.**
The CBL-31 arithmetic law.

## After

A stage note cites CBL-31 here.

## W3

Applied verbatim from lane MC's REGISTER PROPOSAL (review-ACCEPTed).

**CBL-09 — A later rule about lists.**
Later text cites CBL-31 without naming a lane.

Controller note (recorded collision, 2026-10-13, not renumbered): the
register carries two entries numbered CBL-31: Value probes are CALL
spellings (lane VC, line 7); COMPUTE arithmetic
(lane MC, line 14). Cite them by title or lane, not by number alone.
"""
        repo = Repo(reg=reg)
        self.addCleanup(repo.close)

        def blame(_root, rel):
            n = max(reg.count("\n") + 2, 40)
            return [("e" * 40, "docs: a note with no lane")] * n

        result = R.run(repo.root, True, blame_fn=blame, out=io.StringIO())
        text = repo.read()
        self.assertIn("**CBL-32 — COMPUTE arithmetic: glyph and word.**", text)
        self.assertIn("The CBL-32 arithmetic law.", text)
        self.assertIn("A stage note cites CBL-31 here.", text)
        self.assertIn("Later text cites CBL-31 without naming a lane.", text)
        left = [
            o for o in result["occs"]
            if o["line_text"].startswith("A stage note")
            or o["line_text"].startswith("Later text")]
        self.assertEqual(len(left), 2)
        self.assertTrue(all(o["entry"] is None for o in left))


class Checker(unittest.TestCase):
    def test_restatement_is_not_a_duplicate_and_two_entries_are(self):
        text = (
            "**CBL-31 — Value probes are CALL spellings.**\n"
            "> **CBL-31 — a quoted restatement of the same rule.**\n"
            "**CBL-31 — COMPUTE arithmetic: glyph and word.**\n"
            "**New rule CBL-09 — not a heading of its own number family.**\n"
            "**CBL-09 — Real rule.**\n"
        )
        dups = CK.duplicate_headings(text)
        self.assertEqual(list(dups), ["CBL-31"])
        self.assertEqual(len(dups["CBL-31"]), 2)

    def test_checker_passes_after_apply(self):
        repo = Repo()
        self.addCleanup(repo.close)
        before = CK.duplicate_headings(repo.read())
        self.assertIn("CBL-31", before)
        R.run(repo.root, True, blame_fn=cabol_blame, out=io.StringIO())
        self.assertEqual(CK.duplicate_headings(repo.read()), {})


class RealRegisters(unittest.TestCase):
    def test_ruling_bases_and_mapping(self):
        root = os.path.abspath(os.path.join(
            os.path.dirname(__file__), "..", "..", ".."))
        path = os.path.join(root, REGISTER)
        if not os.path.isfile(path):
            self.skipTest("registers not in this tree")
        entries, texts = R.load_entries(root)
        R.build_phrases(entries)
        _minted, bases = R.allocate(entries, texts)
        applied = any(e.current_id != e.catalogue_old for e in entries)
        if not applied:
            self.assertEqual(bases["CBL"], 51)
            self.assertEqual(bases["ABA"], 45)
            self.assertEqual(bases["KRD"], 40)
            self.assertEqual(bases["PAS"], 33)
        got = {(e.lane, e.catalogue_old, e.new_id) for e in entries}
        expect = {
            ("VC", "CBL-31", "CBL-31"),
            ("IC", "CBL-31", "CBL-51"),
            ("TC", "CBL-31", "CBL-52"),
            ("MC", "CBL-31", "CBL-53"),
            ("SC", "CBL-31", "CBL-54"),
            ("DS", "CBL-31", "CBL-55"),
            ("VA", "ABA-25", "ABA-25"),
            ("DA", "ABA-25", "ABA-45"),
            ("TA", "ABA-25", "ABA-46"),
            ("MA", "ABA-25", "ABA-47"),
            ("VK", "KRD-20", "KRD-20"),
            ("DK", "KRD-20", "KRD-40"),
            ("TK", "KRD-20", "KRD-41"),
            ("IK", "KRD-21", "KRD-21"),
            ("MK", "KRD-21", "KRD-42"),
            ("VP", "PAS-22", "PAS-22"),
            ("RP", "PAS-22", "PAS-33"),
            ("MP", "PAS-22", "PAS-34"),
        }
        self.assertEqual(got, expect)
        self.assertEqual(len(entries), 18)


class BlameParser(unittest.TestCase):
    def test_porcelain_subjects(self):
        sample = "\n".join([
            "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa 1 1 1",
            "summary gap-closure(M-C): lane report",
            "\tsee CBL-31",
            "bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb 2 2",
            "summary docs: note",
            "\tplain",
        ])
        got = R.parse_blame(sample)
        self.assertEqual(got, [
            ("a" * 40, "gap-closure(M-C): lane report"),
            ("b" * 40, "docs: note"),
        ])


def quiet_blame(text):
    rows = [("e" * 40, "docs: a note with no lane")] * (text.count("\n") + 2)

    def blame(_root, _rel):
        return rows

    return blame


class NotePlacement(unittest.TestCase):
    def test_three_line_bold_heading_keeps_its_text(self):
        reg = """# Synthetic

## W1

Applied verbatim from lane VC's REGISTER PROPOSAL (review-ACCEPTed).

**CBL-31 — Value probes are CALL spellings, not invented syntax.**

## W2

Applied verbatim from lane MC's REGISTER PROPOSAL (review-ACCEPTed).

**CBL-31 — Wrapped heading keeps its words together
across the second physical line and closes on the
third line.** Body starts here.

Controller note (recorded collision, 2026-10-13, not renumbered): the
register carries two entries numbered CBL-31: Value probes are CALL
spellings (lane VC, line 7); Wrapped heading keeps its words together
(lane MC, line 13). Cite them by title or lane, not by number alone.
"""
        repo = Repo(reg=reg)
        self.addCleanup(repo.close)
        R.run(repo.root, True, blame_fn=quiet_blame(reg), out=io.StringIO())
        text = repo.read()
        self.assertIn(
            "**CBL-32 — Wrapped heading keeps its words together\n"
            "across the second physical line and closes on the\n"
            "third line.** (renumbered from CBL-31 on 2026-10-14, ruling 12) "
            "Body starts here.",
            text)
        self.assertNotIn("renumbered from CBL-31 on 2026-10-14, ruling 12\n", text)
        snap = text
        R.run(repo.root, True, blame_fn=quiet_blame(snap), out=io.StringIO())
        self.assertEqual(snap, repo.read())

    def test_blockquote_heading_keeps_its_prefix(self):
        reg = """# Synthetic

## W1

Applied verbatim from lane VC's REGISTER PROPOSAL (review-ACCEPTed).

**CBL-31 — Value probes are CALL spellings, not invented syntax.**

## W2

Applied verbatim from lane TC's REGISTER PROPOSAL (review-ACCEPTed).

> **CBL-31 — Quoted fences stay one blockquote heading
> and close on this bound.** The fence reads the range.

Controller note (recorded collision, 2026-10-13, not renumbered): the
register carries two entries numbered CBL-31: Value probes are CALL
spellings (lane VC, line 7); Quoted fences stay one blockquote heading
(lane TC, line 13). Cite them by title or lane, not by number alone.
"""
        repo = Repo(reg=reg)
        self.addCleanup(repo.close)
        R.run(repo.root, True, blame_fn=quiet_blame(reg), out=io.StringIO())
        text = repo.read()
        self.assertIn(
            "> **CBL-32 — Quoted fences stay one blockquote heading\n"
            "> and close on this bound.** (renumbered from CBL-31 "
            "on 2026-10-14, ruling 12) The fence reads the range.",
            text)
        self.assertNotIn("> renumbered from", text)
        self.assertNotIn("\nrenumbered from", text)

    def test_atx_heading_gets_an_italic_paragraph(self):
        reg = """# Synthetic

### PAS-22 — Value token predicates keep the original number

### PAS-22 — Typed redeemer payload reads stay an ATX heading

**DO** — read the payload.

Controller note (recorded collision, 2026-10-13, not renumbered): the
register carries two entries numbered PAS-22: Value token predicates
(lane VP, line 3); Typed redeemer payload reads (lane RP, line 5).
Cite them by title or lane, not by number alone.
"""
        repo = Repo(reg=reg)
        self.addCleanup(repo.close)
        R.run(repo.root, True, blame_fn=quiet_blame(reg), out=io.StringIO())
        text = repo.read()
        italic = "*Renumbered from PAS-22 on 2026-10-14 (ruling 12).*"
        self.assertIn(
            "### PAS-23 — Typed redeemer payload reads stay an ATX heading\n"
            "\n"
            + italic + "\n"
            "\n"
            "**DO** — read the payload.",
            text)
        self.assertEqual(R.scan_text("p.md", italic + "\n", [], [], "md"), [])
        snap = text
        R.run(repo.root, True, blame_fn=quiet_blame(snap), out=io.StringIO())
        self.assertEqual(snap, repo.read())

    def test_inline_note_is_not_a_citation(self):
        noted = (
            "**CBL-32 — COMPUTE arithmetic: glyph and word.** "
            "(renumbered from CBL-31 on 2026-10-14, ruling 12)\n")
        self.assertEqual(R.scan_text("n.md", noted, [], [], "md"), [])
        both = noted.rstrip("\n") + " See CBL-31 probes.\n"
        occs = R.scan_text("n.md", both, [], [], "md")
        self.assertEqual(len(occs), 1)
        cited = occs[0]["line_text"][occs[0]["start"]:occs[0]["end"]]
        self.assertEqual(cited, "CBL-31")
        self.assertIn("probes", occs[0]["line_text"][occs[0]["end"]:])
        self.assertLess(both.index("renumbered"), occs[0]["start"])


if __name__ == "__main__":
    unittest.main()
