#!/usr/bin/env python3
"""Bite tests for the CABOL corpus ledger checker (ADDENDUM 16).

Each test forges one violation class and asserts the checker fails with
the expected CABOL-CR code; a final test asserts the clean fixture passes.
Structural rules run in-process against a synthetic one-unit corpus;
CR-012 coverage bites run in-process against the real ledger tables;
CR-013 capability-probe bites run against the real battery module;
CR-014 own-input bites run a real record against the module contexts;
two more tests run the real checker on real units
(CU-111, CU-016) in --no-exec mode.

Run: python3 scripts/test_check_cabol_corpus_records.py
"""

import copy
import io
import json
import os
import re
import shutil
import sys
import tempfile
import unittest
from unittest.mock import patch

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(REPO, "scripts"))
import check_cabol_corpus_records as C  # noqa: E402
import cabol_corpus_batteries as B  # noqa: E402

REAL_CORPUS = os.path.join(REPO, "examples", "corpus-idiomatic",
                           "cardano-2026-08-29")


def _write(path, text):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w") as f:
        f.write(text)


HDR_TMPL = """      * unit-id: CU-999-bite-fixture
      * corpus-row: CC-0999
      * source-repo: Example/biterepo
      * source-commit: abc123
      * source-path: x/y.ak
      * source-sha256: {h}
      * license: MIT
      * purpose: spending
      * base-commit: bd9aa099f7
      * date: 2026-11-29
      * lane: bite
      * datum: Constr 0 [x].
      * redeemer: Constr 0 [].
       IDENTIFICATION DIVISION.
       CONTRACT-ID. BITE.
       PROCEDURE DIVISION.
       ACCEPT.
"""

CABOL_SEC = ("## cabol\n- net acceptance: exact on the test arm; the "
             "placeholder census reads zero while unfilled so the arm "
             "rejects as-shipped.\n")


class Bite:
    """One forged fixture: absolute artifact paths work with the checker's
    os.path.join(REPO, artifact) joins, so no root redirection is needed."""

    def __init__(self, mutate=None):
        self.tmp = tempfile.mkdtemp(prefix="cabol-bite-")
        self.udir = os.path.join(self.tmp, "CU-999-bite-fixture")
        os.makedirs(self.udir)
        self.cache = os.path.join(self.tmp, "cache")
        os.makedirs(os.path.join(self.cache, "CU-999-bite-fixture"))
        _write(os.path.join(self.cache, "CU-999-bite-fixture", "y.ak"),
               "contract")
        self.h = C.sha256_file(
            os.path.join(self.cache, "CU-999-bite-fixture", "y.ak"))
        art = os.path.join(self.udir, "CU-999-bite-fixture.cabol")
        _write(art, HDR_TMPL.format(h=self.h))
        self.units = {
            "CU-999-bite-fixture": {
                "unit_id": "CU-999-bite-fixture",
                "disposition": "selected",
                "source": {"repo": "Example/biterepo",
                           "commit": "abc123", "path": "x/y.ak"},
                "source_sha256": self.h,
            }
        }
        _write(os.path.join(self.udir, "SOURCE.md"),
               ("# SOURCE\n\n- **Source repo (upstream):** Example/biterepo\n"
                "- **Pinned commit:** abc123\n- **Source path:** x/y.ak\n"
                "- **Source sha256:** " + self.h + "\n- **License:** MIT\n"))
        _write(os.path.join(self.udir, "LIMITATIONS.md"),
               "# LIMITATIONS\n\n" + CABOL_SEC)
        with open(os.path.join(self.udir, "LIMITATIONS.md")) as _lf:
            _lim = _lf.read()
        _m = re.search(r"## cabol\n(.*?)(?=\n## |\Z)", _lim, re.S)
        _start = _lim[:_m.start()].count("\n") + 2
        _lines = [_start, _start + _m.group(1).count("\n")] if _m else None
        _write(os.path.join(self.udir, "VERIFICATION.md"),
               "# VERIFICATION\n")
        self.audit = {
            "unit_id": "CU-999-bite-fixture",
            "purpose_hdr": "* purpose: spending",
            "script_purpose": "SPENDING",
            "datum": {"shape": "Constr 0 [x]", "lines": [12, 12]},
            "redeemer": {"shape": "Constr 0 []", "lines": [13, 13]},
            "placeholders": [],
            "net": "exact on the test arm",
            "auditor": "bite",
        }
        self.rec = {
            "artifact": art,
            "artifact_sha256": C.sha256_file(art),
            "batteries": [{
                "battery": "arm-ok",
                "expect_cabol": "ACCEPT",
                "expect_original": "ACCEPT",
                "kind": "wire",
                "note": "arm exact",
                "verdict_default": "ACCEPT",
                "verdict_o1": "ACCEPT",
            }, {
                "battery": "arm-no",
                "expect_cabol": "REJECT",
                "expect_original": "REJECT",
                "kind": "wire",
                "note": "arm rejects",
                "verdict_default": "REJECT",
                "verdict_o1": "REJECT",
            }],
            "class": "FAITHFUL",
            "compiler_base": C.BASE_COMMIT,
            "files": sorted(os.listdir(self.udir)),
            "gaps": [],
            "limitations_cabol_lines": _lines,
            "placeholders": [],
            "pluc": C.PLUC,
            "purpose": "SPENDING",
            "schema": "cabol.corpus-record.v1",
            "source_commit": "abc123",
            "source_path": "x/y.ak",
            "source_repo": "Example/biterepo",
            "source_sha256": self.h,
            "unit_id": "CU-999-bite-fixture",
            "units_jsonl_row": True,
        }
        self.manifest = {
            "CU-999-bite-fixture": {
                "unit_id": "CU-999-bite-fixture",
                "repo": "Example/biterepo",
                "commit": "abc123",
                "path": "x/y.ak",
                "sha256": self.h,
                "origin": "mirror",
            }
        }
        self.results = {}
        for b in self.rec["batteries"]:
            for level in ("default", "O1"):
                self.results[("CU-999-bite-fixture", level,
                              b["battery"])] = {
                    "battery": b["battery"],
                    "expect_cabol": b["expect_cabol"],
                    "expect_original": b["expect_original"],
                    "kind": b["kind"],
                    "level": level,
                    "match": True,
                    "unit_id": "CU-999-bite-fixture",
                    "uplc_sha256": "0" * 64,
                    "verdict": b["expect_cabol"],
                }
        if mutate:
            mutate(self)
        import cabol_corpus_batteries as _B
        _B.BATTERIES["CU-999-bite-fixture"] = [
            {"battery": b["battery"],
             "expect_cabol": b["expect_cabol"],
             "expect_original": b["expect_original"],
             "kind": b["kind"]} for b in self.rec["batteries"]]

    def run_all(self):
        C.check_record_pins(self.rec, self.units)
        C.check_record_files(self.rec)
        C.check_record_header(self.rec)
        C.check_record_batteries(self.rec)
        C.check_record_disclosure(self.rec)
        C.check_record_anchors(self.rec,
                               {"CU-999-bite-fixture": self.audit})
        C.check_record_originals(self.rec, self.manifest, self.cache)
        C.check_record_verdicts(self.rec, self.results)

    def teardown(self):
        import cabol_corpus_batteries as _B
        _B.BATTERIES.pop("CU-999-bite-fixture", None)
        shutil.rmtree(self.tmp, ignore_errors=True)




def expect_fail(bite_fn, code):
    try:
        bite_fn()
    except C.Fail as e:
        assert e.code == code, "want %s got %s (%s)" % (code, e.code, e)
        return
    raise AssertionError("expected failure " + code)


def real_record(uid):
    for line in open(os.path.join(REAL_CORPUS, "cabol-ledger",
                                  "records.jsonl")):
        r = json.loads(line)
        if r["unit_id"] == uid:
            return copy.deepcopy(r)
    raise AssertionError("no record " + uid)


def real_tables():
    records = []
    with open(os.path.join(REAL_CORPUS, "cabol-ledger",
                           "records.jsonl")) as f:
        for line in f:
            line = line.strip()
            if line:
                records.append(json.loads(line))
    units = {}
    with open(os.path.join(REPO, "corpus-idiomatic",
                           "cardano-2026-08-29", "units.jsonl")) as f:
        for line in f:
            line = line.strip()
            if line:
                u = json.loads(line)
                if u.get("unit_id"):
                    units[u["unit_id"]] = u
    audits = {}
    with open(os.path.join(REAL_CORPUS, "cabol-ledger",
                           "audit-inputs.jsonl")) as f:
        for line in f:
            line = line.strip()
            if line:
                a = json.loads(line)
                audits[a["unit_id"]] = a
    return records, units, audits


class TestBites(unittest.TestCase):
    def test_clean_fixture_passes(self):
        b = Bite()
        try:
            b.run_all()
        finally:
            b.teardown()

    def test_cr001_pin_drift(self):
        b = Bite(lambda f: f.rec.update(source_commit="zzzz"))
        try:
            expect_fail(lambda: C.check_record_pins(b.rec, b.units),
                        "CABOL-CR-001")
        finally:
            b.teardown()

    def test_cr001_ledger_drift(self):
        def mut(f):
            f.units["CU-999-bite-fixture"]["source"]["commit"] = "zzzz"
        b = Bite(mut)
        try:
            expect_fail(lambda: C.check_record_pins(b.rec, b.units),
                        "CABOL-CR-001")
        finally:
            b.teardown()

    def test_cr002_sha_mismatch(self):
        b = Bite(lambda f: f.rec.update(artifact_sha256="0" * 64))
        try:
            expect_fail(lambda: C.check_record_files(b.rec),
                        "CABOL-CR-002")
        finally:
            b.teardown()

    def test_cr002_unscanned_file(self):
        def mut(f):
            _write(os.path.join(f.udir, "EXTRA.txt"), "x")
        b = Bite(mut)
        try:
            expect_fail(lambda: C.check_record_files(b.rec),
                        "CABOL-CR-002")
        finally:
            b.teardown()

    def test_cr003_header_unit_mismatch(self):
        def mut(f):
            art = os.path.join(f.udir, "CU-999-bite-fixture.cabol")
            s = open(art).read().replace("CU-999-bite-fixture", "CU-000-x",
                                         1)
            open(art, "w").write(s)
            f.rec["artifact_sha256"] = C.sha256_file(art)
        b = Bite(mut)
        try:
            expect_fail(lambda: C.check_record_header(b.rec),
                        "CABOL-CR-003")
        finally:
            b.teardown()

    def test_cr003_header_missing_bullet(self):
        # Whole-header scan: dropping any required bullet fails CR-003.
        def mut(f):
            art = os.path.join(f.udir, "CU-999-bite-fixture.cabol")
            kept = [l for l in open(art).read().splitlines()
                    if "lane:" not in l]
            open(art, "w").write("\n".join(kept) + "\n")
        b = Bite(mut)
        try:
            expect_fail(lambda: C.check_record_header(b.rec),
                        "CABOL-CR-003")
        finally:
            b.teardown()

    def test_cr004_battery_set_parity(self):
        rec = real_record("CU-111-opshin-example-simple-script")
        rec["batteries"] = rec["batteries"][:-1]
        expect_fail(lambda: C.check_record_batteries(rec),
                    "CABOL-CR-004")

    def test_cr004_faithful_with_gap(self):
        rec = real_record("CU-111-opshin-example-simple-script")
        rec["batteries"].append({
            "battery": "forged-gap",
            "expect_cabol": "REJECT",
            "expect_original": "ACCEPT",
            "kind": "gap",
            "note": "forged",
        })
        expect_fail(lambda: C.check_record_batteries(rec),
                    "CABOL-CR-004")

    def test_cr004_partial_without_accept(self):
        rec = real_record("CU-005-cardano-foundation-template-auction-aike")
        for row in rec["batteries"]:
            if row["expect_original"] == "ACCEPT":
                row["expect_original"] = "REJECT"
        expect_fail(lambda: C.check_record_batteries(rec),
                    "CABOL-CR-004")

    def test_cr004_gap_relabeled_wire(self):
        # A gap row relabeled wire (REJECT,REJECT) hides a disclosed
        # capability gap as an ordinary rejection; the record must be
        # pinned to the battery module, not just the battery name set.
        rec = real_record("CU-012-cardano-foundation-template-crowdfund-sc")
        for row in rec["batteries"]:
            if row["kind"] == "gap":
                row["kind"] = "wire"
                row["expect_original"] = "REJECT"
                row["expect_cabol"] = "REJECT"
        expect_fail(lambda: C.check_record_batteries(rec),
                    "CABOL-CR-004")

    def test_cr004_expect_drift(self):
        # Editing one expect on a wire row (agree/class rules still
        # hold for PARTIAL) must fail the module pinning.
        rec = real_record("CU-012-cardano-foundation-template-crowdfund-sc")
        for row in rec["batteries"]:
            if row["battery"] == "goal-unmet-withdraw":
                row["expect_original"] = "ACCEPT"
        expect_fail(lambda: C.check_record_batteries(rec),
                    "CABOL-CR-004")

    def test_cr005_gap_note_unbound(self):
        def mut(f):
            f.rec["batteries"].append({
                "battery": "arm-gap",
                "expect_cabol": "REJECT",
                "expect_original": "ACCEPT",
                "kind": "gap",
                "note": "quux flibbertigibbet xyzzy",
            })
            f.rec["class"] = "PARTIAL"
        b = Bite(mut)
        try:
            expect_fail(lambda: C.check_record_disclosure(b.rec),
                        "CABOL-CR-005")
        finally:
            b.teardown()

    def test_cr005_lines_drift(self):
        # The recorded ## cabol location must equal the section the
        # disclosure check reads; a forged range fails.
        rec = real_record("CU-012-cardano-foundation-template-crowdfund-sc")
        rec["limitations_cabol_lines"] = [1, 2]
        expect_fail(lambda: C.check_record_disclosure(rec),
                    "CABOL-CR-005")

    def test_cr006_verdict_mismatch(self):
        def mut(f):
            key = ("CU-999-bite-fixture", "default", "arm-ok")
            f.results[key]["verdict"] = "REJECT"
            f.results[key]["match"] = False
        b = Bite(mut)
        try:
            expect_fail(lambda: C.check_record_verdicts(b.rec, b.results),
                        "CABOL-CR-006")
        finally:
            b.teardown()

    def test_cr006_missing_row(self):
        def mut(f):
            f.results.clear()
        b = Bite(mut)
        try:
            expect_fail(lambda: C.check_record_verdicts(b.rec, b.results),
                        "CABOL-CR-006")
        finally:
            b.teardown()

    def test_cr006_error_row_noncompile(self):
        # A unit that fails to compile (or pluc errors) records an
        # ERROR row with match False; the checker must fail CR-006.
        def mut(f):
            key = ("CU-999-bite-fixture", "default", "arm-ok")
            f.results[key] = dict(f.results[key], verdict="ERROR",
                                  match=False,
                                  error="compile-rc=1")
        b = Bite(mut)
        try:
            expect_fail(lambda: C.check_record_verdicts(b.rec, b.results),
                        "CABOL-CR-006")
        finally:
            b.teardown()

    def test_cr006_recorded_verdict_forged(self):
        # The record's own verdict_default must equal the executed
        # verdict: a hand-edited record that claims ACCEPT where the
        # runner observed REJECT fails CR-006.
        def mut(f):
            for b in f.rec["batteries"]:
                if b["battery"] == "arm-ok":
                    b["verdict_default"] = "ACCEPT"
            key = ("CU-999-bite-fixture", "default", "arm-ok")
            f.results[key] = dict(f.results[key], verdict="REJECT",
                                  match=False)
        b = Bite(mut)
        try:
            expect_fail(lambda: C.check_record_verdicts(b.rec, b.results),
                        "CABOL-CR-006")
        finally:
            b.teardown()

    def test_cr006_recorded_verdict_null(self):
        # A null recorded verdict binds no execution: the checker
        # must fail CR-006 even when the results file has the row.
        def mut(f):
            for b in f.rec["batteries"]:
                if b["battery"] == "arm-ok":
                    b["verdict_default"] = None
        b = Bite(mut)
        try:
            expect_fail(lambda: C.check_record_verdicts(b.rec, b.results),
                        "CABOL-CR-006")
        finally:
            b.teardown()

    def test_cr010_compiler_drift(self):
        b = Bite()
        try:
            b.rec["compiler_base"] = "deadbeef00"
            expect_fail(lambda: C.check_record_global(b.rec),
                        "CABOL-CR-010")
        finally:
            b.teardown()

    def test_cr010_pluc_drift(self):
        b = Bite()
        try:
            b.rec["pluc"] = "/nix/store/ffffffff-pluc-0.0.0/bin/pluc"
            expect_fail(lambda: C.check_record_global(b.rec),
                        "CABOL-CR-010")
        finally:
            b.teardown()

    def test_cr007_manifest_drift(self):
        def mut(f):
            f.manifest["CU-999-bite-fixture"]["commit"] = "zzzz"
        b = Bite(mut)
        try:
            expect_fail(lambda: C.check_record_originals(
                b.rec, b.manifest, b.cache), "CABOL-CR-007")
        finally:
            b.teardown()

    def test_cr007_cache_tampered(self):
        def mut(f):
            _write(os.path.join(f.cache, "CU-999-bite-fixture", "y.ak"),
                   "tampered")
        b = Bite(mut)
        try:
            expect_fail(lambda: C.check_record_originals(
                b.rec, b.manifest, b.cache), "CABOL-CR-007")
        finally:
            b.teardown()

    def test_cr008_gap_without_accept(self):
        rec = real_record("CU-001-cardano-foundation-template-anonymous-da")
        rec["class"] = "RECORDED GAP"
        rec["batteries"].append({
            "battery": "forged-accept",
            "expect_cabol": "ACCEPT",
            "expect_original": "ACCEPT",
            "kind": "wire",
            "note": "forged",
        })
        expect_fail(lambda: C.check_record_batteries(rec),
                    "CABOL-CR-004")

    def test_cr008_faithful_lists_gaps(self):
        rec = real_record("CU-029-cardano-foundation-template-simple-trans")
        rec["gaps"] = [{"battery": "x", "note": "forged"}]
        expect_fail(lambda: C.check_record_batteries(rec),
                    "CABOL-CR-008")

    def test_cr008_noartifact_carries_batteries(self):
        rec = real_record("CU-237-pluthon-low-level-examples")
        rec["batteries"] = [{
            "battery": "forged",
            "expect_cabol": "REJECT",
            "expect_original": "ACCEPT",
            "kind": "gap",
            "note": "forged",
        }]
        expect_fail(lambda: C.check_record_batteries(rec),
                    "CABOL-CR-008")

    def test_cr008_gaps_drop(self):
        # Dropping a gap entry while keeping the battery row hides the
        # recorded gap; the gaps list must equal the module gap rows.
        rec = real_record("CU-012-cardano-foundation-template-crowdfund-sc")
        rec["gaps"] = []
        expect_fail(lambda: C.check_record_batteries(rec),
                    "CABOL-CR-008")

    def test_cr011_anchor_cites_prose(self):
        def mut(f):
            f.audit["datum"]["lines"] = [16, 16]
        b = Bite(mut)
        try:
            expect_fail(lambda: C.check_record_anchors(
                b.rec, {"CU-999-bite-fixture": b.audit}),
                "CABOL-CR-011")
        finally:
            b.teardown()

    def test_cr011_anchor_out_of_range(self):
        def mut(f):
            f.audit["redeemer"]["lines"] = [9999, 9999]
        b = Bite(mut)
        try:
            expect_fail(lambda: C.check_record_anchors(
                b.rec, {"CU-999-bite-fixture": b.audit}),
                "CABOL-CR-011")
        finally:
            b.teardown()

    def test_cr011_purpose_drift(self):
        # The record purpose must equal the audited wire purpose.
        rec = real_record("CU-012-cardano-foundation-template-crowdfund-sc")
        _, _, audits = real_tables()
        rec["purpose"] = "MINTING"
        expect_fail(lambda: C.check_record_anchors(rec, audits),
                    "CABOL-CR-011")

    def test_cr011_placeholders_drop(self):
        # Dropping an unresolved-cell placeholder hides a fail-closed
        # dependency; the record must equal the audit-inputs row.
        rec = real_record("CU-021-cardano-foundation-template-htlc-aiken")
        _, _, audits = real_tables()
        assert rec["placeholders"], "fixture unit lost its placeholders"
        rec["placeholders"] = []
        expect_fail(lambda: C.check_record_anchors(rec, audits),
                    "CABOL-CR-011")

    def test_cr012_coverage_clean(self):
        records, units, audits = real_tables()
        C.check_coverage(records, units, audits)

    def test_cr012_missing_record(self):
        records, units, audits = real_tables()
        dropped = [r for r in records
                   if r["unit_id"] !=
                   "CU-111-opshin-example-simple-script"]
        assert len(dropped) == len(records) - 1
        expect_fail(lambda: C.check_coverage(dropped, units, audits),
                    "CABOL-CR-012")

    def test_cr012_extra_record(self):
        records, units, audits = real_tables()
        forged = copy.deepcopy(records[0])
        forged["unit_id"] = "CU-000-forged-unit"
        expect_fail(lambda: C.check_coverage(records + [forged], units,
                                             audits),
                    "CABOL-CR-012")

    def test_cr012_missing_audit(self):
        records, units, audits = real_tables()
        audits = {k: v for k, v in audits.items()
                  if k != "CU-111-opshin-example-simple-script"}
        expect_fail(lambda: C.check_coverage(records, units, audits),
                    "CABOL-CR-012")

    def test_cr012_all_artifacts_executed(self):
        records, units, audits = real_tables()
        self.assertEqual({}, B.UNCOMPILABLE)
        for uid in ("CU-085-merkleized-validator",
                    "CU-229-scalus-merkle-patricia-forestry"):
            rec = next(r for r in records if r["unit_id"] == uid)
            self.assertIsNotNone(rec["artifact"])
            self.assertIsNone(rec["uncompilable"])
            self.assertEqual("FAITHFUL", rec["class"])
            self.assertTrue(B.BATTERIES[uid])
            self.assertEqual(len(B.BATTERIES[uid]), len(rec["batteries"]))
        C.check_coverage(records, units, audits)

    def test_cr012_uncompilable_exemption_load_bearing(self):
        # No live exemption remains. Simulate a refused artifact, then
        # remove only its exemption and prove that coverage fails.
        uid = "CU-229-scalus-merkle-patricia-forestry"
        records, units, audits = real_tables()
        records = [dict(r, batteries=[], uncompilable="test refusal",
                        **{"class": "RECORDED GAP"})
                   if r["unit_id"] == uid else r for r in records]
        with patch.dict(B.BATTERIES):
            del B.BATTERIES[uid]
            with patch.dict(B.UNCOMPILABLE, {uid: "test refusal"}):
                C.check_coverage(records, units, audits)
            expect_fail(lambda: C.check_coverage(records, units, audits),
                        "CABOL-CR-012")

    def test_cr012_uncompilable_lists_rows(self):
        records, units, audits = real_tables()
        uid = "CU-229-scalus-merkle-patricia-forestry"
        with patch.dict(B.UNCOMPILABLE, {uid: "test refusal"}):
            expect_fail(lambda: C.check_coverage(records, units, audits),
                        "CABOL-CR-012")

    def test_cu229_empty_tree(self):
        uid = "CU-229-scalus-merkle-patricia-forestry"
        with open(C.params_sidecar(uid)) as fh:
            self.assertEqual({"params": [{"name": "FORESTRY-ROOT",
                                         "data": "5820" + "00" * 32}]},
                             json.load(fh))
        rows = B.BATTERIES[uid]
        self.assertGreaterEqual(len(rows), 26)
        self.assertEqual(len(rows), len({r["battery"] for r in rows}))
        self.assertEqual({"acc-empty-verify-nonmembership",
                          "acc-empty-nonmembership-any-key", "acc-empty-insert"},
                         {r["battery"] for r in rows if r["expect_cabol"] == "ACCEPT"})
        for r in rows:
            self.assertEqual(r["expect_original"], r["expect_cabol"])

    def test_cu085_battery_invariants(self):
        # Positive control: CU-085 now carries a real battery whose
        # accepting rows encode the delegated_validation (.ak:81-99)
        # gate exactly: envelope Constr 0 [I index, I second], the
        # map entry AT that 0-based index keyed by
        # Withdraw(Script(85 x28)) = Constr 2 [Constr 1 [B hash]]
        # with value Constr 0 [I n] == datum Constr 0 [I n].
        uid = "CU-085-merkleized-validator"
        assert uid not in B.UNCOMPILABLE
        rows = B.BATTERIES[uid]
        self.assertGreaterEqual(len(rows), 25)
        CC = B.C
        good_key = CC.Constr(2, (CC.Constr(1, (CC.b(bytes([0x85]) * 28),)),))

        def parts(r):
            ctx = r["ctx"]
            spend = ctx.fields[1]
            entries = ctx.fields[0].fields[9].pairs
            datum = ctx.fields[2].fields[1]
            return spend, entries, datum

        by_name = {r["battery"]: r for r in rows}
        for name in ("first-position", "middle-position",
                     "last-position", "index-100",
                     "large-input-value", "negative-input-match",
                     "wrong-position-correct-elsewhere",
                     "malformed-key-arity-extra-field",
                     "wrong-credential-hash", "wrong-redeemer-tag",
                     "wrong-redeemer-arity-extra-field",
                     "wrong-redeemer-input", "negative-index",
                     "omitted-datum", "empty-redeemers",
                     "other-purpose-minting"):
            assert name in by_name, name
        for r in rows:
            assert ".ak:81-99" in r["note"], r["battery"]
        for name in ("first-position", "middle-position",
                     "last-position", "index-100",
                     "large-input-value", "negative-input-match"):
            r = by_name[name]
            assert (r["expect_original"], r["expect_cabol"]) == \
                ("ACCEPT", "ACCEPT"), name
            spend, entries, datum = parts(r)
            assert spend.tag == 0 and len(spend.fields) == 2, name
            idx = spend.fields[0].value
            assert 0 <= idx < len(entries), name
            key, value = entries[idx]
            assert key == good_key, name
            assert value.tag == 0 and len(value.fields) == 1, name
            assert datum.fields[0] == value, name
        self.assertEqual(by_name["first-position"]["ctx"]
                         .fields[1].fields[0].value, 0)
        big = by_name["index-100"]
        self.assertEqual(big["ctx"].fields[1].fields[0].value, 100)
        self.assertEqual(len(big["ctx"].fields[0].fields[9].pairs),
                         101)
        no_wrap = by_name["index-10000-no-wrap"]
        self.assertEqual(no_wrap["ctx"].fields[1].fields[0].value, 10000)
        self.assertEqual(no_wrap["expect_cabol"], "REJECT")
        wrong = by_name["wrong-position-correct-elsewhere"]
        _, entries, _ = parts(wrong)
        assert wrong["expect_original"] == "REJECT"
        assert any(k == good_key for k, _v in entries)
        assert by_name["omitted-datum"]["expect_original"] == "REJECT"
        assert by_name["empty-redeemers"]["expect_original"] == "REJECT"
        assert by_name["other-purpose-minting"]["kind"] == "purpose"

    def test_cr012_phantom_uncompilable(self):
        # An UNCOMPILABLE entry whose artifact compiles is a phantom
        # exemption hiding executable rows: the checker must fail
        # CR-012. Uses the real compiler on a real compilable unit.
        exe = os.path.join(REPO, "_build", "default", "src", "cabol.exe")
        if not os.path.isfile(exe):
            self.skipTest("no built cabol.exe")
        records, _, _ = real_tables()
        saved = B.UNCOMPILABLE
        B.UNCOMPILABLE = dict(
            saved, **{"CU-111-opshin-example-simple-script":
                      "bite-forged blocker"})
        try:
            with tempfile.TemporaryDirectory(
                    prefix="cabol-phantom-") as workdir:
                expect_fail(lambda: C.check_uncompilable_genuine(
                    records, exe, workdir), "CABOL-CR-012")
        finally:
            B.UNCOMPILABLE = saved

    def test_cr012_uncompilable_genuine(self):
        exe = os.path.join(REPO, "_build", "default", "src", "cabol.exe")
        if not os.path.isfile(exe):
            self.skipTest("no built cabol.exe")
        records, _, _ = real_tables()
        with tempfile.TemporaryDirectory(prefix="cabol-genuine-") as workdir:
            C.check_uncompilable_genuine(records, exe, workdir)
            # Keep the refusal path exercised even with an empty real table.
            src = os.path.join(workdir, "invalid.cabol")
            _write(src, "       IDENTIFICATION DIVISION.\n")
            uid = "invalid-test-artifact"
            with patch.dict(B.UNCOMPILABLE, {uid: "incomplete program"}):
                C.check_uncompilable_genuine(
                    [{"unit_id": uid, "artifact": src}], exe, workdir)

    def test_cr013_cap_probes_clean(self):
        C.check_capability_probes()

    def test_cr013_cap_probe_missing(self):
        # Dropping a probe while the gap claim stands must fail:
        # the claim would ship without its capability probe.
        saved = B.CAP_PROBES
        B.CAP_PROBES = {k: v for k, v in saved.items()
                        if k != "CAP-11"}
        try:
            expect_fail(C.check_capability_probes, "CABOL-CR-013")
        finally:
            B.CAP_PROBES = saved

    def test_cr013_cap_probe_orphan(self):
        # A probe pointed at a non-gap row binds nothing; the real
        # claim it abandoned is then uncovered.
        saved = B.CAP_PROBES
        forged = dict(saved)
        forged["CAP-11"] = dict(saved["CAP-11"], battery="payout-shaped")
        B.CAP_PROBES = forged
        try:
            expect_fail(C.check_capability_probes, "CABOL-CR-013")
        finally:
            B.CAP_PROBES = saved

    def test_cr013_cap_probe_file_missing(self):
        # A probe entry without its probe program on disk fails.
        saved = B.CAP_PROBES
        forged = dict(saved)
        cid = sorted(saved)[0]
        forged[cid] = dict(saved[cid], probe=cid + "-no-such-file.cabol")
        B.CAP_PROBES = forged
        try:
            expect_fail(C.check_capability_probes, "CABOL-CR-013")
        finally:
            B.CAP_PROBES = saved

    def test_cr013_cap_probe_missing_builtin_empty(self):
        # A probe entry without its missing-builtin name fails: the
        # checker must pin the exact CALL spelling under test.
        saved = B.CAP_PROBES
        forged = dict(saved)
        cid = sorted(saved)[0]
        forged[cid] = dict(saved[cid], missing_builtin="")
        B.CAP_PROBES = forged
        try:
            expect_fail(C.check_capability_probes, "CABOL-CR-013")
        finally:
            B.CAP_PROBES = saved

    def test_cr013_cap_waiver_missing(self):
        # Dropping a waiver while the gap claim stands must fail.
        saved = getattr(B, "CAP_WAIVERS", {})
        if "CAP-02" not in saved:
            # Wave 3e-1: CAP-02 retired with its gap row (CU-082 FAITHFUL).
            self.skipTest("CAP-02 waiver retired")
        B.CAP_WAIVERS = {k: v for k, v in saved.items()
                         if k != "CAP-02"}
        try:
            expect_fail(C.check_capability_probes, "CABOL-CR-013")
        finally:
            B.CAP_WAIVERS = saved

    def test_cr013_cap_waiver_orphan(self):
        # A waiver pointed at a non-gap row binds nothing.
        saved = getattr(B, "CAP_WAIVERS", {})
        forged = dict(saved)
        base = saved.get("CAP-02") or {
            "unit": B.CAP_PROBES["CAP-11"]["unit"], "battery": "x",
            "capability": "x", "reason": "x"}
        forged["CAP-02"] = dict(base, battery="payout-shaped")
        B.CAP_WAIVERS = forged
        try:
            expect_fail(C.check_capability_probes, "CABOL-CR-013")
        finally:
            B.CAP_WAIVERS = saved

    def test_cr014_own_input_clean(self):
        rec = real_record("CU-012-cardano-foundation-template-crowdfund-sc")
        C.check_own_input_presence(rec)

    def test_cr014_own_input_missing(self):
        # A source-accepting row whose context loses TXID_A#0 is no
        # longer source-accepting: the checker must fail CR-014.
        uid = "CU-012-cardano-foundation-template-crowdfund-sc"
        rec = real_record(uid)
        saved = B.BATTERIES[uid]
        stripped = []
        for r in saved:
            if r["battery"] == "valid-withdraw":
                ctx = r["ctx"]
                txinfo = ctx.fields[0]
                txinfo2 = type(txinfo)(
                    txinfo.tag,
                    (type(txinfo.fields[0])(()),) + txinfo.fields[1:])
                ctx2 = type(ctx)(ctx.tag, (txinfo2,) + ctx.fields[1:])
                assert not B.row_has_own_input(ctx2)
                stripped.append(dict(r, ctx=ctx2))
            else:
                stripped.append(r)
        B.BATTERIES[uid] = stripped
        try:
            expect_fail(lambda: C.check_own_input_presence(rec),
                        "CABOL-CR-014")
        finally:
            B.BATTERIES[uid] = saved

    def test_cr014_non_member_skipped(self):
        # CU-041 accepts without an own input and is outside
        # OWN_INPUT_UNITS (its source takes the input-free branch),
        # so the rule must not touch it.
        rec = real_record(
            "CU-041-cardano-foundation-template-vesting-aike")
        assert rec["unit_id"] not in B.OWN_INPUT_UNITS
        C.check_own_input_presence(rec)

    def test_cu225_resolve_recorded_gap(self):
        # r4 honesty: the shipped Resolve arm compares the treasury
        # datum headMp to the unresolved WS-HEAD-POLICY empty
        # placeholder, so every source-accepting Resolve (real
        # 28-byte headMp, one-asset own input, beacon treasury)
        # rejects as-shipped. The row is an ACCEPT/REJECT gap row,
        # the record class is RECORDED GAP, and both executed
        # verdicts are REJECT. A PARTIAL/wire ACCEPT here would
        # re-ship the r3 misdiagnosis (placeholder-keyed ACCEPTs
        # prove nothing about source fidelity).
        rows = [r for r in B.BATTERIES["CU-225-hydrozoa"]
                if r["battery"] == "resolve"]
        assert len(rows) == 1
        assert (rows[0]["expect_original"], rows[0]["expect_cabol"],
                rows[0]["kind"]) == ("ACCEPT", "REJECT", "gap")
        assert B.row_has_own_input(rows[0]["ctx"])
        rec = real_record("CU-225-hydrozoa")
        assert rec["class"] == "RECORDED GAP"
        rb = [b for b in rec["batteries"] if b["battery"] == "resolve"]
        assert len(rb) == 1
        assert (rb[0]["expect_original"], rb[0]["expect_cabol"],
                rb[0]["kind"]) == ("ACCEPT", "REJECT", "gap")
        assert (rb[0]["verdict_default"],
                rb[0]["verdict_o1"]) == ("REJECT", "REJECT")

    def test_cap_probes_genuine_form(self):
        # r5: every capability probe is a minimal well-formed CABOL
        # program whose refusal must fire at a valid CALL
        # "<missing-builtin>" construct at builtin resolution with
        # "Unknown function", never at a generic header or at a
        # made-up verb's Syntax error. The r4 probes were vacuous
        # (invented COBOL verbs refused at Syntax error regardless
        # of capability). Waived syntax-level gaps live in
        # B.CAP_WAIVERS instead of probe files.
        for pid, p in sorted(B.CAP_PROBES.items()):
            assert p.get("missing_builtin"), \
                pid + ": probe needs its missing-builtin spelling"
            path = os.path.join(REPO, "scripts", "cabol_cap_probes",
                                p["probe"])
            with open(path) as f:
                lines = f.read().splitlines()
            code = [l for l in lines
                    if not l.strip().startswith("*")]
            proc = [i for i, l in enumerate(code)
                    if l.strip().upper().startswith(
                        "PROCEDURE DIVISION")]
            assert len(proc) == 1, pid + ": want one PROCEDURE DIVISION"
            assert "USING" in code[proc[0]].upper(), \
                pid + ": bare PROCEDURE DIVISION header"
            assert re.search(r"(?im)^\s*END\s+CONTRACT\s+\S+\s*\.\s*$",
                             "\n".join(code)), \
                pid + ": missing END CONTRACT"
            body = "\n".join(code[proc[0] + 1:])
            norm = lambda s: re.sub(r"[^a-z0-9]", "", s.lower())
            assert norm(p["capability"]) in norm(body), \
                pid + ": capability construct not in procedure body"
            call_lines = [l for l in code[proc[0] + 1:]
                          if re.search(r'(?i)^\s*CALL\s+"',
                                       l)]
            assert call_lines, pid + ": no CALL construct in body"
            want = '"%s"' % p["missing_builtin"]
            assert any(want in l for l in call_lines), \
                pid + ": body does not CALL " + want

    def test_cap_waivers_genuine_form(self):
        # r5: syntax-level gaps with no CALL spelling carry an
        # explicit structured waiver, not a made-up-verb probe.
        # r7: CAP-06 is a probe again (own-input count has a CALL
        # spelling, count-tx-inputs-at-own-address, refused with
        # Unknown function; validator parameters spell via CBL-41
        # and stay unrendered only behind the fail-closed Buy).
        waivers = getattr(B, "CAP_WAIVERS", {})
        assert set(waivers) <= {"CAP-02", "CAP-10"}, \
            "want waivers within CAP-02 and CAP-10, got " + \
            ",".join(sorted(waivers))
        for pid, w in sorted(waivers.items()):
            for field in ("unit", "battery", "capability", "reason"):
                assert w.get(field), pid + ": waiver empty " + field
            rows = dict((r["battery"], r) for r in
                        B.BATTERIES.get(w["unit"], []))
            row = rows.get(w["battery"])
            assert row is not None and row.get("kind") == "gap", \
                pid + ": waiver binds no gap row"
            assert w["capability"].lower() in \
                (row.get("note") or "").lower(), \
                pid + ": waiver capability not quoted in gap note"
            assert pid not in B.CAP_PROBES, \
                pid + ": waived gap must not also carry a probe"
            probe_path = os.path.join(REPO, "scripts", "cabol_cap_probes")
            orphans = [f for f in os.listdir(probe_path)
                       if f.startswith(pid + "-")]
            assert not orphans, \
                pid + ": waived gap must not ship a probe file"

    def test_cap_probes_refuse_at_construct(self):
        # r5: compile every probe and prove the refusal is an
        # "Unknown function" diagnostic at the CALL line inside the
        # procedure body (past the PROCEDURE DIVISION ... USING
        # header). A Syntax-error refusal proves nothing about the
        # capability and fails this test.
        import subprocess
        exe = os.path.join(REPO, "_build", "default", "src", "cabol.exe")
        if not os.path.isfile(exe):
            self.skipTest("no built cabol.exe")
        for pid, p in sorted(B.CAP_PROBES.items()):
            path = os.path.join(REPO, "scripts", "cabol_cap_probes",
                                p["probe"])
            with open(path) as f:
                lines = f.read().splitlines()
            code = [l for l in lines
                    if not l.strip().startswith("*")]
            proc = [i for i, l in enumerate(code)
                    if l.strip().upper().startswith(
                        "PROCEDURE DIVISION")]
            assert len(proc) == 1, pid
            header_no = None
            for i, l in enumerate(lines):
                if (not l.strip().startswith("*") and
                        l.strip().upper().startswith(
                            "PROCEDURE DIVISION")):
                    header_no = i + 1
            call_no = None
            for i, l in enumerate(lines):
                if (not l.strip().startswith("*") and
                        re.search(r'(?i)^\s*CALL\s+"%s"' %
                                  re.escape(p["missing_builtin"]),
                                  l.strip())):
                    call_no = i + 1
                    break
            assert call_no is not None, \
                pid + ": CALL line not found in probe file"
            assert call_no > header_no, pid + ": CALL above header"
            pr = subprocess.run([exe, "compile", path],
                                capture_output=True, text=True,
                                timeout=120)
            assert pr.returncode != 0, \
                pid + ": probe compiled (falsifies the gap claim)"
            diag = pr.stdout + pr.stderr
            assert "Unknown function" in diag, \
                pid + ": refusal is not a builtin-resolution " \
                "Unknown function (vacuous Syntax-error probe?)"
            assert p["missing_builtin"] in diag, \
                pid + ": diagnostic does not name " + \
                p["missing_builtin"]
            assert "Syntax error" not in diag and \
                "CABOL-SYNTAX-ERROR" not in diag, \
                pid + ": probe fails at Syntax error (vacuous verb)"
            m = re.search(r":(\d+):\d+: Invalid CALL usage: "
                          r"Unknown function", diag)
            assert m, pid + ": no located Unknown-function diagnostic"
            assert int(m.group(1)) == call_no, \
                pid + ": Unknown function at line %s, want CALL " \
                "line %s" % (m.group(1), call_no)

    def test_real_units_structural(self):
        for uid in ("CU-111-opshin-example-simple-script",
                    "CU-016-cardano-foundation-template-editable-nft"):
            p = subprocess_run(
                [sys.executable,
                 os.path.join(REPO, "scripts",
                              "check_cabol_corpus_records.py"),
                 "--no-exec", "--unit", uid])
            assert p == 0, uid


def subprocess_run(cmd):
    import subprocess
    return subprocess.run(cmd, capture_output=True, text=True,
                          timeout=280).returncode


if __name__ == "__main__":
    unittest.main(verbosity=2)
