# Copyright Moritz Angermann <moritz@zw3rk.com>, zw3rk pte. ltd.
# SPDX-License-Identifier: Apache-2.0
"""Tests for the lane dashboard: the free-text readings and the HTTP surface."""

import contextlib
import io
import json
import subprocess
import sys
import tempfile
import threading
import unittest
import urllib.error
import urllib.request
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "lane_dashboard"))
import lane_dashboard as ld  # noqa: E402


def report(progress):
    return "## Progress\n\n" + progress + "\n\n# Report\n\nM9 appears here and must not count.\n"


class ProgressTest(unittest.TestCase):
    def position(self, progress, count):
        return ld.milestone_in_work(ld.parse_progress(report(progress)), count)

    def test_fields_and_status(self):
        parsed = ld.parse_progress(report(
            "Status: IN PROGRESS\nDone: M1; M2 typed program.\nIn work: M3 step 1:\n  primitives.\nNext: lists; M4."))
        self.assertEqual(parsed["status"], "IN PROGRESS")
        self.assertEqual(parsed["done"], "M1; M2 typed program.")
        self.assertEqual(parsed["in_work"], "M3 step 1: primitives.")
        self.assertEqual(parsed["next"], "lists; M4.")
        self.assertNotIn("M9", parsed["raw"])

    def test_in_work_names_the_milestone(self):
        self.assertEqual(self.position("Status: IN PROGRESS\nDone: M1; M2.\nIn work: M3 step 1.\nNext: M4.", 4), 3)

    def test_bulleted_labels_and_ranges(self):
        progress = "Status: IN PROGRESS\n- Done: baseline; M1-M3 done; M4-step0.\n- In work: M4-step1 strictness.\n- Next: library."
        self.assertEqual(self.position(progress, 4), 4)

    def test_other_label_spellings(self):
        progress = "Status: IN PROGRESS\nSteps done: brief read; M1 tests done.\nStep in work: M1 lane test commands.\nNext: M2 tests."
        self.assertEqual(self.position(progress, 5), 1)

    def test_falls_back_to_the_milestone_before_next(self):
        progress = "Status: IN PROGRESS\n- Done: baseline; M1 implemented.\n- In work: full lane suite running.\n- Next: M2 general lowering; M3."
        self.assertEqual(self.position(progress, 5), 1)

    def test_setup_before_the_first_milestone(self):
        progress = "Status: IN PROGRESS\n- Done: read the rules.\n- In work: baseline build.\n- Next: baseline record; M1 tests."
        self.assertEqual(self.position(progress, 4), 0)

    def test_done_and_empty(self):
        self.assertEqual(self.position("Status: DONE\nDone: everything.", 4), 5)
        self.assertEqual(ld.milestone_in_work(ld.parse_progress(""), 4), 0)
        self.assertEqual(self.position("Status: IN PROGRESS\nIn work: M7 something.", 4), 4)


class LoopLogTest(unittest.TestCase):
    LOG = "\n".join([
        "loop[ep-x]: start 2026-10-12 13:50:32, base 5fe1d6bcd, head 5fe1d6bcd",
        "loop[ep-x]: round 1, session db233429-7ad8-401f-a147-f3fe0be2da8e, start 2026-10-12 13:50:32, head 5fe1d6bcd, prompt a.txt",
        "agent loop failed: model failed: model stream idle timeout after 180000ms",
        "loop[ep-x]: round 1 ended 2026-10-12 15:15:31, muse exit 1, head 7d2dc282e, new commits 5, status 'IN PROGRESS'",
        "loop[ep-x]: round 2, session 11111111-7ad8-401f-a147-f3fe0be2da8e, start 2026-10-12 15:15:31, head 7d2dc282e, prompt b.txt",
    ])

    def test_open_round(self):
        state = ld.parse_loop_log(self.LOG)
        self.assertEqual((state["round"], state["round_started"], state["round_open"]), (2, "2026-10-12 15:15:31", True))
        self.assertEqual((state["rounds_failed"], state["timeouts"], state["finished"]), (1, 1, False))

    def test_old_prefix_and_stop(self):
        log = "\n".join([
            "loop: round 1, session 992a94c6-f7cd-4d2a-9feb-a285773d2770, start 2026-10-12 13:03:01, head bb6e6712c",
            "loop: round 1 ended 2026-10-12 14:48:53, muse exit 0, head ffb9afa5b, new commits 4, status 'DONE'",
            "loop: stop on status",
            "loop: finished 2026-10-12 14:48:53, head ffb9afa5b, lane commits 5",
        ])
        state = ld.parse_loop_log(log)
        self.assertEqual((state["round"], state["round_open"], state["rounds_failed"]), (1, False, 0))
        self.assertTrue(state["finished"])
        self.assertEqual(state["stop_reason"], "stop on status")


    def test_a_loop_that_was_started_again(self):
        log = "\n".join([
            "loop[ep-x]: round 1, session 992a94c6-f7cd-4d2a-9feb-a285773d2770, start 2026-10-12 14:03:48, head eb5d97d07, prompt a.txt",
            "loop[ep-x]: round 1 ended 2026-10-12 17:50:09, muse exit 0, head d3c79fb19, new commits 6, status 'BLOCKED'",
            "loop[ep-x]: stop on status",
            "loop[ep-x]: finished 2026-10-12 17:50:09, head d3c79fb19, lane commits 6",
            "loop[ep-x]: start 2026-10-12 18:12:00, base eb5d97d07, head 19ebae1d6",
            "loop[ep-x]: round 1, session 11111111-f7cd-4d2a-9feb-a285773d2770, start 2026-10-12 18:12:00, head 19ebae1d6, prompt b.txt",
        ])
        state = ld.parse_loop_log(log)
        self.assertEqual((state["round_open"], state["finished"], state["stop_reason"]), (True, False, None))
        self.assertEqual(state["round_started"], "2026-10-12 18:12:00")


class ServerTest(unittest.TestCase):
    """One real repository with one lane worktree, served over HTTP."""

    @classmethod
    def setUpClass(cls):
        cls.tmp = tempfile.TemporaryDirectory()
        root = Path(cls.tmp.name)
        repo, lane = root / "repo", root / "lane"

        def git(cwd, *args):
            subprocess.run(["git", "-c", "commit.gpgsign=false", "-c", "user.name=t", "-c", "user.email=t@example.org", *args],
                           cwd=cwd, check=True, capture_output=True)

        repo.mkdir()
        git(repo, "init", "-q", "-b", "master")
        (repo / "a.txt").write_text("a\n")
        git(repo, "add", "a.txt")
        git(repo, "commit", "-q", "-m", "base commit")
        git(repo, "worktree", "add", "-q", "-b", "family/x", str(lane), "HEAD")
        (lane / "reports").mkdir()
        (lane / "reports" / "X.md").write_text(report("Status: IN PROGRESS\nDone: M1.\nIn work: M2 lowering.\nNext: M3."))
        git(lane, "add", "reports/X.md")
        git(lane, "commit", "-q", "-m", "lane: M1 done")
        (lane / "scratch.txt").write_text("in work\n")
        (root / "x.log").write_text(LoopLogTest.LOG)
        config = {"title": "T", "repo": str(repo), "integration_branch": "master", "report_dir": "reports",
                  "lanes": [{"name": "X", "slug": "x", "worktree": str(lane), "branch": "family/x", "base": "master",
                             "report": "X.md", "log": "x.log", "milestones": ["one", "two", "three"]},
                            {"name": "Later", "worktree": str(root / "missing"), "base": "master", "milestones": ["one"]}]}
        cls.config = config
        cls.server = ld.make_server(config, str(root), 0)
        cls.port = cls.server.server_address[1]
        threading.Thread(target=cls.server.serve_forever, daemon=True).start()

    @classmethod
    def tearDownClass(cls):
        cls.server.shutdown()
        cls.server.server_close()
        cls.tmp.cleanup()

    def get(self, path, host=None):
        request = urllib.request.Request(f"http://127.0.0.1:{self.port}{path}")
        if host:
            request.add_header("Host", host)
        return urllib.request.urlopen(request, timeout=10)

    def test_state(self):
        state = json.load(self.get("/api/state"))
        lane, later = state["lanes"]
        self.assertEqual([commit["subject"] for commit in lane["commits"]], ["lane: M1 done"])
        self.assertEqual([step["state"] for step in lane["milestones"]], ["done", "work", "todo"])
        self.assertEqual((lane["position"], lane["uncommitted"], lane["activity"]), (2, 1, "between rounds"))
        self.assertEqual(lane["loop"]["round"], 2)
        self.assertEqual([commit["subject"] for commit in state["integration"]["commits"]], ["base commit"])
        self.assertEqual(lane["base"], state["integration"]["commits"][0]["hash"])
        self.assertEqual((later["exists"], later["activity"], later["commits"]), (False, "not started", []))

    def test_lanes_file_is_read_again(self):
        """The controller's phase and review note come from the lanes file. An
        edit shows without a restart, and a broken file keeps the last picture."""
        edited = json.loads(json.dumps(self.config))
        edited["lanes"][0].update(phase="fix-up", review="Two defects; fix-up runs.")
        answers = [edited, ValueError("broken lanes file")]

        def reload():
            answer = answers.pop(0)
            if isinstance(answer, Exception):
                raise answer
            return answer

        cache = ld.Cache(self.config, None, seconds=3600.0, reload=reload)
        lane = json.loads(cache.get())["lanes"][0]
        self.assertEqual((lane["activity"], lane["review"]), ("fix-up", "Two defects; fix-up runs."))
        errors = io.StringIO()
        with contextlib.redirect_stderr(errors):
            cache.refresh()
        self.assertIn("broken lanes file", errors.getvalue())
        self.assertEqual(json.loads(cache.get())["lanes"][0]["activity"], "fix-up")

    def test_git_takes_no_lock(self):
        """Reading a lane must not take its index lock: the lane commits there."""
        script = "import os, sys; sys.stdout.write(os.environ.get('GIT_OPTIONAL_LOCKS', 'unset'))"
        self.assertEqual(ld.run([sys.executable, "-c", script]), "0")

    def test_page_and_refusals(self):
        self.assertIn(b"Lane dashboard", self.get("/").read())
        with self.assertRaises(urllib.error.HTTPError) as missing:
            self.get("/nope")
        self.assertEqual(missing.exception.code, 404)
        with self.assertRaises(urllib.error.HTTPError) as rebound:
            self.get("/api/state", host="evil.example:80")
        self.assertEqual(rebound.exception.code, 403)


if __name__ == "__main__":
    unittest.main()
