#!/usr/bin/env python3
# Copyright 2026 Moritz Angermann <moritz@zw3rk.com>, zw3rk pte. ltd.
# SPDX-License-Identifier: Apache-2.0
"""Tests for scripts/contract_review/contract_review.py.

Run:
  python3 -B -m unittest -q scripts/test/contract_review/test_contract_review.py
"""

import io
import json
import subprocess
import sys
import tempfile
import threading
import unittest
import urllib.error
import urllib.request
from contextlib import redirect_stdout
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "contract_review"))

import contract_review as cr  # noqa: E402


SOURCE = "program P;\nbegin\n  require a;\n  require b;\n  accept\nend.\n"


class LanguageTest(unittest.TestCase):
    def test_extension_selects_language(self):
        self.assertEqual(cr.language_of("examples/a.cabol"), "cabol")
        self.assertEqual(cr.language_of("x/y.pascard"), "pascard")
        self.assertEqual(cr.language_of("x/y.abas"), "adabasic")
        self.assertEqual(cr.language_of("x/y.karda"), "karda")
        self.assertEqual(cr.language_of("x/y.clog"), "cardalog")

    def test_other_files_are_not_contracts(self):
        self.assertIsNone(cr.language_of("x/y.uplc"))
        self.assertIsNone(cr.language_of("README.md"))
        self.assertIsNone(cr.language_of("cabol"))


class AnchorTest(unittest.TestCase):
    def test_line_and_column_are_one_based(self):
        self.assertEqual(cr.line_col(SOURCE, 0), (1, 1))
        self.assertEqual(cr.line_col(SOURCE, SOURCE.index("begin")), (2, 1))
        self.assertEqual(cr.line_col(SOURCE, SOURCE.index("require a")), (3, 3))

    def test_columns_count_code_points_not_bytes(self):
        text = "a — b\n✅ ok\n"
        self.assertEqual(cr.line_col(text, text.index("b")), (1, 5))
        self.assertEqual(cr.line_col(text, text.index("ok")), (2, 3))

    def test_anchor_records_quote_position_and_context(self):
        start = SOURCE.index("require b")
        anchor = cr.make_anchor(SOURCE, start, start + len("require b"))
        self.assertEqual(anchor["quote"], "require b")
        self.assertEqual((anchor["start_line"], anchor["start_col"]), (4, 3))
        self.assertEqual((anchor["end_line"], anchor["end_col"]), (4, 12))
        self.assertTrue(SOURCE[:start].endswith(anchor["prefix"]))
        self.assertTrue(SOURCE[start + 9:].startswith(anchor["suffix"]))

    def test_anchor_rejects_empty_and_out_of_range(self):
        for start, end in ((3, 3), (5, 2), (-1, 4), (0, len(SOURCE) + 1)):
            with self.assertRaises(ValueError):
                cr.make_anchor(SOURCE, start, end)


class LocateTest(unittest.TestCase):
    def comment(self, text, needle, nth=0):
        start = -1
        for _ in range(nth + 1):
            start = text.index(needle, start + 1)
        return cr.make_anchor(text, start, start + len(needle))

    def test_unchanged_text_is_exact(self):
        c = self.comment(SOURCE, "accept")
        found = cr.locate(SOURCE, c)
        self.assertEqual(found["state"], "exact")
        self.assertEqual(found["start"], c["start"])

    def test_shifted_quote_is_moved(self):
        c = self.comment(SOURCE, "accept")
        edited = "(* header *)\n" + SOURCE
        found = cr.locate(edited, c)
        self.assertEqual(found["state"], "moved")
        self.assertEqual(edited[found["start"]:found["end"]], "accept")
        self.assertEqual(found["start_line"], 6)

    def test_repeated_quote_uses_context(self):
        # "require" occurs twice; the comment is on the second one.
        c = self.comment(SOURCE, "require", nth=1)
        edited = "(* header *)\n" + SOURCE
        found = cr.locate(edited, c)
        self.assertEqual(found["state"], "moved")
        self.assertEqual(found["start_line"], 5)

    def test_deleted_quote_is_orphaned(self):
        c = self.comment(SOURCE, "require b")
        found = cr.locate(SOURCE.replace("require b", "require c"), c)
        self.assertEqual(found["state"], "orphaned")
        self.assertNotIn("start", found)


class RelatedTest(unittest.TestCase):
    PATHS = [
        "examples/corpus/CU-1/CU-1.cabol",
        "examples/corpus/CU-1/CU-1.karda",
        "examples/corpus/CU-1/CU-1.clog",
        "examples/corpus/CU-2/CU-2.cabol",
        "examples/family/FC05/pascard/vault.pascard",
        "examples/family/FC05/pascard/claim.pascard",
        "examples/family/FC05/adabasic/port.abas",
        "examples/family/FC05/cabol/ref.cabol",
        "examples/pascard/shared_signer.pascard",
        "examples/karda/shared_signer.karda",
        "examples/karda/vault.karda",
        "examples/complex/htlc_swap.cabol",
    ]

    def test_same_directory_same_stem(self):
        self.assertEqual(
            cr.related("examples/corpus/CU-1/CU-1.karda", self.PATHS),
            ["examples/corpus/CU-1/CU-1.cabol", "examples/corpus/CU-1/CU-1.clog"],
        )

    def test_sibling_language_directories_same_stem(self):
        self.assertEqual(
            cr.related("examples/pascard/shared_signer.pascard", self.PATHS),
            ["examples/karda/shared_signer.karda"],
        )

    def test_unit_directory_with_language_subdirectories(self):
        self.assertEqual(
            cr.related("examples/family/FC05/pascard/vault.pascard", self.PATHS),
            [
                "examples/family/FC05/adabasic/port.abas",
                "examples/family/FC05/cabol/ref.cabol",
                "examples/family/FC05/pascard/claim.pascard",
            ],
        )

    def test_lone_contract_has_no_related_files(self):
        self.assertEqual(cr.related("examples/complex/htlc_swap.cabol", self.PATHS), [])


class StoreTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.store = cr.Store(Path(self.tmp.name) / "store")

    def add(self, needle="accept", body="Why bare accept?"):
        start = SOURCE.index(needle)
        return self.store.add("x/p.pascard", SOURCE, start, start + len(needle), body)

    def test_ids_are_sequential_and_records_persist(self):
        first, second = self.add(), self.add("begin", "note")
        self.assertEqual((first["id"], second["id"]), ("CR-0001", "CR-0002"))
        reopened = cr.Store(self.store.directory).comments()
        self.assertEqual([c["id"] for c in reopened], ["CR-0002", "CR-0001"])  # file order
        self.assertEqual(reopened[1]["quote"], "accept")
        self.assertEqual(reopened[1]["language"], "pascard")
        self.assertEqual(reopened[1]["status"], "open")

    def test_ids_are_not_reused_after_delete(self):
        self.add()
        self.store.delete("CR-0001")
        self.assertEqual(self.add()["id"], "CR-0002")

    def test_store_is_one_json_object_per_line(self):
        self.add(body="first line\nsecond line — with a dash")
        lines = (self.store.directory / "comments.jsonl").read_text("utf-8").splitlines()
        self.assertEqual(len(lines), 1)
        self.assertEqual(json.loads(lines[0])["body"], "first line\nsecond line — with a dash")

    def test_body_is_required(self):
        with self.assertRaises(ValueError):
            self.add(body="   ")

    def test_resolve_and_reopen(self):
        self.add()
        resolved = self.store.update("CR-0001", status="resolved", resolution="Fixed in abc123")
        self.assertEqual(resolved["status"], "resolved")
        self.assertEqual(resolved["resolution"], "Fixed in abc123")
        self.assertIsNotNone(resolved["resolved_at"])
        reopened = self.store.update("CR-0001", status="open")
        self.assertEqual(reopened["status"], "open")
        self.assertIsNone(reopened["resolved_at"])

    def test_unknown_id_and_status_are_errors(self):
        with self.assertRaises(KeyError):
            self.store.update("CR-0009", body="x")
        self.add()
        with self.assertRaises(ValueError):
            self.store.update("CR-0001", status="done")

    def test_reviewed_marks(self):
        self.store.set_reviewed("x/p.pascard", "abc", commit="c0ffee")
        mark = self.store.reviewed()["x/p.pascard"]
        self.assertEqual((mark["sha256"], mark["commit"]), ("abc", "c0ffee"))
        self.store.set_reviewed("x/p.pascard", None)
        self.assertEqual(self.store.reviewed(), {})

    def test_replies_form_a_thread_in_order(self):
        self.add()
        self.assertEqual(self.store.comments()[0]["replies"], [])
        self.store.reply("CR-0001", "Which accept do you mean?", by="agent")
        self.store.reply("CR-0001", "The one in the claim arm.", by="reviewer")
        replies = cr.Store(self.store.directory).comments()[0]["replies"]
        self.assertEqual([(r["by"], r["body"]) for r in replies], [
            ("agent", "Which accept do you mean?"),
            ("reviewer", "The one in the claim arm."),
        ])
        self.assertTrue(all(r["at"] for r in replies))

    def test_reply_needs_text_and_a_live_comment(self):
        self.add()
        with self.assertRaises(ValueError):
            self.store.reply("CR-0001", "  ", by="agent")
        with self.assertRaises(KeyError):
            self.store.reply("CR-0007", "hello", by="agent")

    def test_text_without_a_git_identity_is_kept_as_a_snapshot(self):
        comment = self.add()
        self.assertIsNone(comment["commit"])
        self.assertEqual(self.store.snapshot(comment["file_sha256"]), SOURCE)

    def test_committed_text_needs_no_snapshot(self):
        start = SOURCE.index("accept")
        clean = {"commit": "a" * 40, "blob": "b" * 40, "dirty": False}
        comment = self.store.add("x/p.pascard", SOURCE, start, start + 6, "note", clean)
        self.assertEqual((comment["commit"], comment["blob"], comment["dirty"]),
                         ("a" * 40, "b" * 40, False))
        self.assertIsNone(self.store.snapshot(comment["file_sha256"]))


class Fixture(unittest.TestCase):
    """A temporary repository with two contracts and a running server."""

    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.root = Path(self.tmp.name)
        (self.root / "examples/pascard").mkdir(parents=True)
        (self.root / "examples/karda").mkdir(parents=True)
        (self.root / "examples/pascard/p.pascard").write_text(SOURCE, "utf-8")
        (self.root / "examples/karda/p.karda").write_text("ok: 1b\n", "utf-8")
        (self.root / "secret.txt").write_text("not a contract", "utf-8")
        listed = ["examples/karda/p.karda", "examples/pascard/p.pascard", "secret.txt"]
        self.repo = cr.Repo(self.root, lister=lambda: listed)
        self.store = cr.Store(self.root / "store")


class RepoTest(Fixture):
    def test_only_contract_files_are_listed(self):
        self.assertEqual(
            self.repo.contracts(),
            ["examples/karda/p.karda", "examples/pascard/p.pascard"],
        )

    def test_read_refuses_files_outside_the_list(self):
        for path in ("secret.txt", "../etc/passwd", "examples/pascard/missing.pascard"):
            with self.assertRaises(KeyError):
                self.repo.read(path)


class RevisionTest(unittest.TestCase):
    """The file version a comment was made on stays readable."""

    PATH = "examples/pascard/p.pascard"

    def git(self, *args):
        return subprocess.run(["git", *args], cwd=self.root, check=True,
                              capture_output=True, text=True).stdout.strip()

    def commit(self, text, message):
        (self.root / self.PATH).write_text(text, "utf-8")
        self.git("add", self.PATH)
        self.git("-c", "user.name=t", "-c", "user.email=t@example.com",
                 "commit", "-q", "-m", message)
        return self.git("rev-parse", "HEAD")

    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.root = Path(self.tmp.name)
        self.git("init", "-q")
        (self.root / "examples/pascard").mkdir(parents=True)
        self.first = self.commit(SOURCE, "first")
        self.repo = cr.Repo(self.root)
        self.store = cr.Store(self.root / "store")

    def comment(self, needle="accept"):
        text, _ = self.repo.read(self.PATH)
        start = text.index(needle)
        return self.store.add(self.PATH, text, start, start + len(needle), "note",
                              self.repo.revision(self.PATH, text))

    def test_clean_file_records_commit_and_blob(self):
        comment = self.comment()
        self.assertEqual(comment["commit"], self.first)
        self.assertEqual(comment["blob"], self.git("rev-parse", f"HEAD:{self.PATH}"))
        self.assertFalse(comment["dirty"])

    def test_original_is_read_from_git_after_later_commits(self):
        comment = self.comment()
        self.commit(SOURCE.replace("accept", "reject"), "second")
        self.assertEqual(cr.original_text(self.repo, self.store, comment), SOURCE)

    def test_uncommitted_text_is_dirty_and_kept_as_a_snapshot(self):
        edited = SOURCE.replace("require a", "require aa")
        (self.root / self.PATH).write_text(edited, "utf-8")
        comment = self.comment()
        self.assertEqual(comment["commit"], self.first)
        self.assertTrue(comment["dirty"])
        (self.root / self.PATH).write_text(SOURCE, "utf-8")   # the edit is thrown away
        self.assertEqual(cr.original_text(self.repo, self.store, comment), edited)

    def test_original_is_none_when_nothing_holds_the_text(self):
        comment = self.comment()
        comment["blob"], comment["file_sha256"] = "0" * 40, "0" * 64
        self.assertIsNone(cr.original_text(self.repo, self.store, comment))


class ServerTest(Fixture):
    def setUp(self):
        super().setUp()
        self.server = cr.make_server(self.repo, self.store, port=0)
        self.port = self.server.server_address[1]
        thread = threading.Thread(target=self.server.serve_forever, daemon=True)
        thread.start()
        self.addCleanup(thread.join)
        self.addCleanup(self.server.server_close)
        self.addCleanup(self.server.shutdown)

    def call(self, method, path, body=None, headers=None):
        data = None if body is None else json.dumps(body).encode("utf-8")
        send = {"X-Contract-Review": "1", "Content-Type": "application/json"}
        send.update(headers or {})
        request = urllib.request.Request(
            f"http://127.0.0.1:{self.port}{path}", data=data, method=method, headers=send
        )
        try:
            with urllib.request.urlopen(request) as response:
                return response.status, json.loads(response.read() or b"null")
        except urllib.error.HTTPError as error:
            return error.code, json.loads(error.read() or b"null")

    def post_comment(self, needle="accept", body="Why bare accept?"):
        start = SOURCE.index(needle)
        return self.call("POST", "/api/comments", {
            "path": "examples/pascard/p.pascard",
            "start": start, "end": start + len(needle), "quote": needle, "body": body,
        })

    def test_index_page_is_served(self):
        with urllib.request.urlopen(f"http://127.0.0.1:{self.port}/") as response:
            self.assertIn("text/html", response.headers["Content-Type"])
            self.assertIn(b"Contract review", response.read())

    def test_files_lists_contracts_with_counts(self):
        self.post_comment()
        status, payload = self.call("GET", "/api/files")
        self.assertEqual(status, 200)
        by_path = {f["path"]: f for f in payload["files"]}
        self.assertEqual(sorted(by_path), ["examples/karda/p.karda", "examples/pascard/p.pascard"])
        self.assertEqual(by_path["examples/pascard/p.pascard"]["open"], 1)
        self.assertEqual(by_path["examples/pascard/p.pascard"]["language"], "pascard")
        self.assertEqual(by_path["examples/karda/p.karda"]["review"], "unreviewed")

    def test_comment_round_trip_and_reanchor(self):
        status, created = self.post_comment()
        self.assertEqual(status, 201)
        self.assertEqual(created["id"], "CR-0001")
        status, payload = self.call("GET", "/api/file?path=examples/pascard/p.pascard")
        self.assertEqual(status, 200)
        self.assertEqual(payload["text"], SOURCE)
        self.assertEqual(payload["related"], ["examples/karda/p.karda"])
        self.assertEqual(payload["comments"][0]["anchor"]["state"], "exact")
        # The file changes on disk: the comment follows its quote.
        (self.root / "examples/pascard/p.pascard").write_text("(* new *)\n" + SOURCE, "utf-8")
        _, payload = self.call("GET", "/api/file?path=examples/pascard/p.pascard")
        self.assertEqual(payload["comments"][0]["anchor"]["state"], "moved")
        self.assertEqual(payload["comments"][0]["anchor"]["start_line"], 6)

    def test_comment_is_refused_when_the_quote_does_not_match(self):
        start = SOURCE.index("accept")
        status, payload = self.call("POST", "/api/comments", {
            "path": "examples/pascard/p.pascard",
            "start": start, "end": start + 6, "quote": "reject", "body": "x",
        })
        self.assertEqual(status, 409)
        self.assertIn("changed", payload["error"])

    def test_update_resolve_delete(self):
        self.post_comment()
        status, updated = self.call("POST", "/api/comments/CR-0001", {"body": "Edited"})
        self.assertEqual((status, updated["body"]), (200, "Edited"))
        status, resolved = self.call("POST", "/api/comments/CR-0001", {"status": "resolved"})
        self.assertEqual((status, resolved["status"]), (200, "resolved"))
        status, _ = self.call("DELETE", "/api/comments/CR-0001")
        self.assertEqual(status, 200)
        self.assertEqual(self.store.comments(), [])
        status, _ = self.call("DELETE", "/api/comments/CR-0001")
        self.assertEqual(status, 404)

    def test_reviewed_mark_tracks_file_changes(self):
        path = "examples/karda/p.karda"
        status, _ = self.call("POST", "/api/reviewed", {"path": path, "reviewed": True})
        self.assertEqual(status, 200)
        _, payload = self.call("GET", "/api/files")
        self.assertEqual({f["path"]: f["review"] for f in payload["files"]}[path], "reviewed")
        (self.root / path).write_text("ok: 0b\n", "utf-8")
        _, payload = self.call("GET", "/api/files")
        self.assertEqual({f["path"]: f["review"] for f in payload["files"]}[path], "changed")

    def test_reply_from_the_page_is_by_the_reviewer(self):
        self.post_comment()
        self.store.reply("CR-0001", "Done in abc123. Resolve?", by="agent")
        _, payload = self.call("GET", "/api/files")
        waiting = {f["path"]: f["waiting"] for f in payload["files"]}
        self.assertEqual(waiting["examples/pascard/p.pascard"], 1)
        status, updated = self.call("POST", "/api/comments/CR-0001/replies", {"body": "Yes."})
        self.assertEqual(status, 201)
        self.assertEqual([r["by"] for r in updated["replies"]], ["agent", "reviewer"])
        _, payload = self.call("GET", "/api/files")
        waiting = {f["path"]: f["waiting"] for f in payload["files"]}
        self.assertEqual(waiting["examples/pascard/p.pascard"], 0)

    def test_original_serves_the_text_as_commented(self):
        self.post_comment()
        (self.root / "examples/pascard/p.pascard").write_text("program Q;\n", "utf-8")
        status, payload = self.call("GET", "/api/original?id=CR-0001")
        self.assertEqual(status, 200)
        self.assertEqual(payload["text"], SOURCE)
        self.assertEqual(payload["text"][payload["start"]:payload["end"]], "accept")
        status, _ = self.call("GET", "/api/original?id=CR-0404")
        self.assertEqual(status, 404)

    def test_highlighter_script_is_served(self):
        with urllib.request.urlopen(f"http://127.0.0.1:{self.port}/highlight.js") as response:
            self.assertIn("javascript", response.headers["Content-Type"])
            self.assertIn(b"tokenize", response.read())

    def test_paths_outside_the_contract_list_are_refused(self):
        for path in ("secret.txt", "../secret.txt", "/etc/passwd"):
            status, _ = self.call("GET", f"/api/file?path={path}")
            self.assertEqual(status, 404, path)
        status, _ = self.call("POST", "/api/comments", {
            "path": "secret.txt", "start": 0, "end": 3, "quote": "not", "body": "x",
        })
        self.assertEqual(status, 404)

    def test_foreign_host_header_is_refused(self):
        status, _ = self.call("GET", "/api/files", headers={"Host": "evil.example"})
        self.assertEqual(status, 403)

    def test_writes_need_the_review_header(self):
        status, _ = self.call("POST", "/api/reviewed",
                              {"path": "examples/karda/p.karda", "reviewed": True},
                              headers={"X-Contract-Review": ""})
        self.assertEqual(status, 403)
        self.assertEqual(self.store.reviewed(), {})


class CliTest(Fixture):
    def run_cli(self, *args):
        out = io.StringIO()
        with redirect_stdout(out):
            code = cr.main(["--root", str(self.root), "--store", str(self.store.directory), *args],
                           lister=self.repo.lister)
        return code, out.getvalue()

    def test_list_shows_open_comments_with_position_and_quote(self):
        start = SOURCE.index("require b")
        self.store.add("examples/pascard/p.pascard", SOURCE, start, start + 9, "Why b?")
        code, out = self.run_cli("list")
        self.assertEqual(code, 0)
        self.assertIn("CR-0001 [open] examples/pascard/p.pascard 4:3-4:12 (exact)", out)
        self.assertIn("require b", out)
        self.assertIn("Why b?", out)

    def test_resolved_comments_are_hidden_unless_asked(self):
        self.store.add("examples/pascard/p.pascard", SOURCE, 0, 7, "note")
        code, _ = self.run_cli("resolve", "CR-0001", "--note", "done")
        self.assertEqual(code, 0)
        self.assertNotIn("CR-0001", self.run_cli("list")[1])
        listed = self.run_cli("list", "--all")[1]
        self.assertIn("CR-0001 [resolved]", listed)
        self.assertIn("done", listed)

    def test_reply_and_thread_listing(self):
        self.store.add("examples/pascard/p.pascard", SOURCE, 0, 7, "note",
                       {"commit": "abcdef0123456789", "blob": "b" * 40, "dirty": False})
        self.assertEqual(self.run_cli("reply", "CR-0001", "--body", "Looking.")[0], 0)
        self.assertEqual(self.run_cli("reply", "CR-0001", "--body", "Fixed.", "--by", "claude")[0], 0)
        out = self.run_cli("list")[1]
        self.assertIn("(exact) @abcdef012", out)
        self.assertRegex(out, r"agent \S+: Looking\.")
        self.assertRegex(out, r"claude \S+: Fixed\.")
        self.assertEqual(self.run_cli("reply", "CR-0009", "--body", "x")[0], 1)

    def test_original_prints_the_text_as_commented(self):
        self.store.add("examples/pascard/p.pascard", SOURCE, 0, 7, "note")
        (self.root / "examples/pascard/p.pascard").write_text("changed\n", "utf-8")
        code, out = self.run_cli("original", "CR-0001")
        self.assertEqual((code, out), (0, SOURCE))

    def test_json_output_carries_the_current_anchor(self):
        self.store.add("examples/pascard/p.pascard", SOURCE, 0, 7, "note")
        code, out = self.run_cli("list", "--json")
        rows = [json.loads(line) for line in out.splitlines()]
        self.assertEqual(rows[0]["anchor"]["state"], "exact")


if __name__ == "__main__":
    unittest.main()
