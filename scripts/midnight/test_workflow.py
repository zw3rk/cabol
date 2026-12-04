import fcntl
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import time
import unittest

from scripts.midnight.workflow import terminal_event_summary


DRIVER = Path(__file__).with_name("workflow.py").resolve()


def run(args, *, cwd=None, env=None):
    return subprocess.run(
        [sys.executable, str(DRIVER), *map(str, args)],
        cwd=cwd,
        env=env,
        text=True,
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
        check=False,
    )


class WorkflowDriverTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory(prefix="muse-workflow-")
        self.root = Path(self.temp.name) / "repo"
        self.root.mkdir()
        subprocess.run(["git", "init", "-q", "-b", "main", str(self.root)], check=True)
        subprocess.run(["git", "-C", str(self.root), "config", "user.name", "Test"], check=True)
        subprocess.run(["git", "-C", str(self.root), "config", "user.email", "test@example.invalid"], check=True)
        (self.root / ".gitignore").write_text("/build/\n", encoding="utf-8")
        (self.root / "prompt.md").write_text("bounded test prompt\n", encoding="utf-8")
        subprocess.run(["git", "-C", str(self.root), "add", ".gitignore", "prompt.md"], check=True)
        subprocess.run(["git", "-C", str(self.root), "commit", "-qm", "initial"], check=True)
        self.control = self.root / "build" / "muse-workflow"
        result = run(["init", "--root", self.root, "--control-dir", self.control])
        self.assertEqual(0, result.returncode, result.stderr)
        self.config_path = self.control / "workflow.json"
        self.worktree = self.root.parent / "lane-one"
        self.fake_muse = Path(self.temp.name) / "fake-muse"
        self.fake_muse.write_text(
            "#!/usr/bin/env python3\n"
            "import json, os, sys\n"
            "record = os.environ.get('FAKE_MUSE_ARGS')\n"
            "if record: open(record, 'w', encoding='utf-8').write(json.dumps(sys.argv[1:]))\n"
            "kind = os.environ.get('FAKE_MUSE_KIND', 'success')\n"
            "if kind == 'failed':\n"
            " print(json.dumps({'type':'session.failed','terminal':True,'message':'PRIVATE_SENTINEL'}))\n"
            "elif kind == 'limited':\n"
            " print(json.dumps({'type':'session.completed','terminal':True,'finish_reason':'max_model_steps'}))\n"
            "elif kind == 'silent':\n"
            " print(json.dumps({'type':'progress','message':'still working'}))\n"
            "else:\n"
            " print(json.dumps({'type':'session.completed','terminal':True,'status':'completed'}))\n"
            "print('fake stderr', file=sys.stderr)\n",
            encoding="utf-8",
        )
        self.fake_muse.chmod(0o755)
        config = json.loads(self.config_path.read_text(encoding="utf-8"))
        config["lanes"] = [
            {
                "id": "ada",
                "branch": "lane/test-ada",
                "worktree": str(self.worktree),
                "prompt_file": "prompt.md",
                "seconds": 5,
                "max_steps": 3,
                # Missing model/effort deliberately preserves Muse defaults.
            }
        ]
        self.config_path.write_text(json.dumps(config), encoding="utf-8")
        result = run(["prepare", "--control-dir", self.control])
        self.assertEqual(0, result.returncode, result.stderr)

    def tearDown(self):
        self.temp.cleanup()

    def invoke_lane(self, kind):
        env = dict(os.environ, FAKE_MUSE_KIND=kind)
        return run(
            ["run", "--control-dir", self.control, "--workers", "1", "--muse-bin", self.fake_muse],
            env=env,
        )

    def test_terminal_failure_and_step_limit_are_not_success(self):
        failed = self.invoke_lane("failed")
        self.assertEqual(1, failed.returncode)
        self.assertNotIn("PRIVATE_SENTINEL", failed.stdout + failed.stderr)
        runs_dir = self.control / "runs" / "ada"
        failed_status_path = next(runs_dir.glob("*/status.json"))
        failed_status = json.loads(failed_status_path.read_text(encoding="utf-8"))
        self.assertFalse(failed_status["semantic_success"])
        self.assertEqual("failed", failed_status["state"])
        self.assertEqual(["session.failed"], failed_status["terminal_failure_events"])

        limited = self.invoke_lane("limited")
        self.assertEqual(1, limited.returncode)
        latest = json.loads(
            max(runs_dir.glob("*/status.json"), key=lambda path: path.stat().st_mtime_ns).read_text(encoding="utf-8")
        )
        self.assertEqual("incomplete", latest["state"])
        self.assertFalse(latest["semantic_success"])
        self.assertEqual(["session.completed"], latest["incomplete_events"])
        self.assertEqual(2, len(list(runs_dir.glob("*/stdout.jsonl"))))

    def test_completed_run_and_status_report(self):
        args_path = Path(self.temp.name) / "muse-args.json"
        env = dict(os.environ, FAKE_MUSE_KIND="success", FAKE_MUSE_ARGS=str(args_path))
        result = run(
            ["run", "--control-dir", self.control, "--workers", "1", "--muse-bin", self.fake_muse],
            env=env,
        )
        self.assertEqual(0, result.returncode, result.stderr)
        muse_args = json.loads(args_path.read_text(encoding="utf-8"))
        self.assertIn("--trust-workspace", muse_args)
        self.assertIn("--approval-mode", muse_args)
        self.assertLess(muse_args.index("--approval-mode"), len(muse_args) - 1)
        self.assertEqual("never", muse_args[muse_args.index("--approval-mode") + 1])
        self.assertIn("--worktree-existing", muse_args)
        self.assertEqual(str(self.root.resolve()), muse_args[muse_args.index("--workspace") + 1])
        self.assertEqual(str(self.worktree.resolve()), muse_args[muse_args.index("--worktree-existing") + 1])
        self.assertNotEqual(
            muse_args[muse_args.index("--workspace") + 1],
            muse_args[muse_args.index("--worktree-existing") + 1],
        )
        self.assertIn("--max-model-steps", muse_args)
        self.assertNotIn("--model", muse_args)
        self.assertNotIn("--reasoning-effort", muse_args)
        status = run(["status", "--control-dir", self.control, "--json"])
        self.assertEqual(0, status.returncode, status.stderr)
        lane = json.loads(status.stdout)[0]
        self.assertEqual("lane/test-ada", lane["branch"])
        self.assertFalse(lane["dirty"])
        self.assertTrue(lane["latest_run"]["semantic_success"])

    def test_exit_zero_without_terminal_success_is_incomplete(self):
        result = self.invoke_lane("silent")
        self.assertEqual(1, result.returncode)
        latest = json.loads(
            max((self.control / "runs" / "ada").glob("*/status.json"), key=lambda p: p.stat().st_mtime_ns).read_text(encoding="utf-8")
        )
        self.assertEqual("incomplete", latest["state"])
        self.assertEqual(["missing_terminal_success"], latest["incomplete_events"])

    def test_heavy_timeout_kills_its_process_group(self):
        result = run(
            [
                "heavy", "--control-dir", self.control,
                "--seconds", "0.1", "--wait-seconds", "0", "--kill-grace-seconds", "0.2",
                "--", sys.executable, "-c", "import time; time.sleep(5)",
            ],
            cwd=self.root,
        )
        self.assertEqual(124, result.returncode, result.stderr)
        self.assertIn("terminating its process group", result.stderr)

    def test_heavy_lock_stays_held_for_the_child_lifetime(self):
        marker = Path(self.temp.name) / "heavy-started"
        first = subprocess.Popen(
            [
                sys.executable, str(DRIVER), "heavy", "--control-dir", str(self.control),
                "--seconds", "5", "--wait-seconds", "0", "--",
                sys.executable, "-c", f"from pathlib import Path; import time; Path({str(marker)!r}).touch(); time.sleep(1.5)",
            ], cwd=self.root, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True,
        )
        deadline = time.monotonic() + 3
        while not marker.exists() and time.monotonic() < deadline:
            time.sleep(0.05)
        self.assertTrue(marker.exists(), "first heavy child did not start")
        second = run(
            ["heavy", "--control-dir", self.control, "--seconds", "1", "--wait-seconds", "0", "--", sys.executable, "-c", "pass"],
            cwd=self.root,
        )
        self.assertEqual(2, second.returncode)
        self.assertIn("shared heavy-process lock", second.stderr)
        stdout, stderr = first.communicate(timeout=5)
        self.assertEqual(0, first.returncode, stdout + stderr)

    def test_duplicate_lane_writer_is_rejected_across_control_dirs(self):
        slow_muse = Path(self.temp.name) / "slow-muse"
        slow_muse.write_text(
            "#!/usr/bin/env python3\n"
            "import json, time\n"
            "time.sleep(1.5)\n"
            "print(json.dumps({'type':'session.completed','terminal':True,'status':'completed'}))\n",
            encoding="utf-8",
        )
        slow_muse.chmod(0o755)
        first = subprocess.Popen(
            [sys.executable, str(DRIVER), "run", "--control-dir", str(self.control), "--workers", "1", "--muse-bin", str(slow_muse)],
            cwd=self.root, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True,
        )
        deadline = time.monotonic() + 3
        started = False
        while time.monotonic() < deadline:
            if first.stdout and "started session" in first.stdout.readline():
                started = True
                break
            time.sleep(0.05)
        self.assertTrue(started, "first Muse writer did not start")
        other_control = self.root / "build" / "other-muse-workflow"
        other_config = json.loads(self.config_path.read_text(encoding="utf-8"))
        other_config["control_dir"] = str(other_control)
        other_control.mkdir(parents=True)
        other_config_path = other_control / "workflow.json"
        other_config_path.write_text(json.dumps(other_config), encoding="utf-8")
        second = run(["run", "--config", other_config_path, "--workers", "1", "--muse-bin", slow_muse], cwd=self.root)
        self.assertEqual(1, second.returncode)
        self.assertIn("already has a running Muse writer", second.stderr)
        stdout, stderr = first.communicate(timeout=5)
        self.assertEqual(0, first.returncode, stdout + stderr)

    def test_heavy_lock_is_shared_and_wait_is_bounded(self):
        lock_path = self.control / "heavy.lock"
        lock_path.parent.mkdir(parents=True, exist_ok=True)
        with lock_path.open("a+b") as lock:
            fcntl.flock(lock.fileno(), fcntl.LOCK_EX | fcntl.LOCK_NB)
            result = run(
                [
                    "heavy", "--control-dir", self.control,
                    "--seconds", "1", "--wait-seconds", "0",
                    "--", sys.executable, "-c", "pass",
                ],
                cwd=self.root,
            )
            self.assertEqual(2, result.returncode)
            self.assertIn("shared heavy-process lock", result.stderr)
            fcntl.flock(lock.fileno(), fcntl.LOCK_UN)

    def test_muse_jsonl_terminal_envelope(self):
        events = Path(self.temp.name) / "events.jsonl"
        events.write_text(
            json.dumps({
                "record_type": "event",
                "payload_type": "task.lifecycle.failed",
                "payload": {"kind": "task_lifecycle", "event": {"kind": "failed", "reason": "private text"}},
            })
            + "\n"
            + json.dumps({
                "record_type": "event",
                "payload_type": "run.terminal.completed",
                "payload": {"kind": "run_terminal", "terminal": "completed"},
            })
            + "\n",
            encoding="utf-8",
        )
        failures, incomplete, completed, subordinate = terminal_event_summary(events)
        self.assertEqual([], failures)
        self.assertEqual(["task.lifecycle.failed"], subordinate)
        self.assertEqual([], incomplete)
        self.assertEqual(["run.terminal.completed"], completed)

        events.write_text(
            json.dumps({
                "record_type": "event",
                "payload_type": "run.terminal.failed",
                "payload": {"kind": "run_terminal", "terminal": "failed", "reason": "max_model_steps"},
            }) + "\n",
            encoding="utf-8",
        )
        failures, incomplete, completed, subordinate = terminal_event_summary(events)
        self.assertEqual([], failures)
        self.assertEqual(["run.terminal.failed"], incomplete)
        self.assertEqual([], completed)
        self.assertEqual([], subordinate)


if __name__ == "__main__":
    unittest.main()
