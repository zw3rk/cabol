#!/usr/bin/env python3
# Copyright Moritz Angermann <moritz@zw3rk.com>, zw3rk pte. ltd.
# SPDX-License-Identifier: Apache-2.0
"""Live dashboard for parallel implementation lanes.

A lanes file (JSON) names the repository, the integration branch and one
entry per lane: its worktree, branch, base commit, report file, loop log and
milestone titles. `serve` shows one page on 127.0.0.1 that polls /api/state:
the progress of each lane, and a commit graph of the integration branch and
the lane branches that grows as commits arrive.

The tool is read-only. It runs `git log`, `git status` and `pgrep`, and reads
the report and log files. It writes nothing.

    lane_dashboard.py serve --config LANES.json [--port 8766] [--log-dir DIR]
    lane_dashboard.py state --config LANES.json [--log-dir DIR]
"""

import argparse
import concurrent.futures
import json
import os
import re
import subprocess
import sys
import threading
import time
import webbrowser
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

HERE = Path(__file__).resolve().parent
FIELD = "\x1f"
MAX_INTEGRATION_COMMITS = 400


# --- report ---------------------------------------------------------------

_LABELS = (
    ("done", re.compile(r"^(?:steps? )?done\b[^:]*:\s*", re.I)),
    ("in_work", re.compile(r"^(?:step )?in work\b[^:]*:\s*", re.I)),
    ("next", re.compile(r"^next\b[^:]*:\s*", re.I)),
)


def parse_progress(text):
    """Read the `## Progress` section of a lane report.

    Returns the status word and the three free-text fields the lane rules ask
    for (done, in work, next). A field runs until the next label.
    """
    result = {"status": None, "done": "", "in_work": "", "next": "", "raw": ""}
    lines, inside = [], False
    for line in text.splitlines():
        if line.strip().lower().startswith("## progress"):
            inside = True
            continue
        if inside and line.startswith("#"):
            break
        if inside:
            lines.append(line)
    current = None
    for line in lines:
        stripped = line.strip()
        if not stripped:
            continue
        match = re.match(r"^Status:\s*(.+)$", stripped)
        if match and result["status"] is None:
            result["status"] = match.group(1).strip()
            continue
        body = re.sub(r"^[-*]\s+", "", stripped)
        for name, pattern in _LABELS:
            found = pattern.match(body)
            if found:
                current = name
                body = body[found.end():]
                break
        if current:
            result[current] = (result[current] + " " + body).strip()
    result["raw"] = "\n".join(line for line in lines if line.strip())
    return result


def _milestones_in(text):
    """Milestone numbers named in a text, in order. `M1-M3` names 1, 2 and 3."""
    numbers = []
    for match in re.finditer(r"\bM(\d+)(?:\s*(?:-|–|to)\s*M?(\d+)\b)?", text):
        first = int(match.group(1))
        last = int(match.group(2)) if match.group(2) else first
        numbers.extend(range(first, max(first, last) + 1))
    return numbers


def milestone_in_work(progress, count):
    """Which milestone the lane works on: 0 is setup, 1..count a milestone,
    count + 1 means every milestone is done.

    The report is free text, so this is a reading, not a measurement: the
    first milestone named under "in work"; else the one before the first
    named under "next"; else the highest named under "done".
    """
    if (progress.get("status") or "").upper().startswith("DONE"):
        return count + 1
    in_work = _milestones_in(progress.get("in_work", ""))
    upcoming = _milestones_in(progress.get("next", ""))
    done = _milestones_in(progress.get("done", ""))
    if in_work:
        position = in_work[0]
    elif upcoming:
        position = upcoming[0] - 1
    elif done:
        position = max(done)
    else:
        position = 0
    return max(0, min(count, position))


# --- loop log -------------------------------------------------------------

_ROUND_START = re.compile(r"^loop(?:\[[^\]]*\])?: round (\d+), session ([0-9a-f-]+), start (\S+ [0-9:]+)")
_ROUND_END = re.compile(
    r"^loop(?:\[[^\]]*\])?: round (\d+) ended (\S+ \S+), muse exit (\d+), .*new commits (\d+)"
)
_STOP = re.compile(r"^loop(?:\[[^\]]*\])?: (stop[^\n]*|wall-clock limit reached|finished[^\n]*)")


def parse_loop_log(text):
    """Read the lines a lane loop writes: rounds, failures, and its end."""
    state = {
        "round": None,
        "round_started": None,
        "round_open": False,
        "rounds_failed": 0,
        "timeouts": text.count("model stream idle timeout"),
        "finished": False,
        "stop_reason": None,
    }
    for line in text.splitlines():
        start = _ROUND_START.match(line)
        if start:
            state["round"] = int(start.group(1))
            state["round_started"] = start.group(3)
            state["round_open"] = True
            # A round after a stop is a loop that was started again.
            state["finished"], state["stop_reason"] = False, None
            continue
        end = _ROUND_END.match(line)
        if end:
            state["round_open"] = False
            if end.group(3) != "0":
                state["rounds_failed"] += 1
            continue
        stop = _STOP.match(line)
        if stop:
            reason = stop.group(1)
            if reason.startswith("finished"):
                state["finished"] = True
            else:
                state["stop_reason"] = reason
    return state


# --- git and processes ----------------------------------------------------

# The dashboard only reads. Without this, `git status` takes the index lock
# of a lane worktree to refresh it, and a commit or rebase that the lane runs
# in the same moment fails with "index.lock: File exists".
READ_ONLY_GIT = {**os.environ, "GIT_OPTIONAL_LOCKS": "0"}


def run(args, cwd=None, timeout=10):
    try:
        done = subprocess.run(args, cwd=cwd, capture_output=True, text=True, timeout=timeout, env=READ_ONLY_GIT)
    except (OSError, subprocess.TimeoutExpired):
        return ""
    return done.stdout if done.returncode == 0 else ""


def git_log(cwd, revision_range, first_parent=False, limit=None):
    # Author time: it survives the later re-signing of a lane branch, which
    # rewrites the committer time of every commit.
    args = ["git", "log", f"--format=%H{FIELD}%at{FIELD}%s"]
    if first_parent:
        args.append("--first-parent")
    if limit:
        args.append(f"-{limit}")
    args.append(revision_range)
    commits = []
    for line in run(args, cwd=cwd).splitlines():
        parts = line.split(FIELD)
        if len(parts) == 3:
            commits.append({"hash": parts[0], "time": int(parts[1]), "subject": parts[2]})
    return commits


def read_text(path):
    try:
        return Path(path).read_text("utf-8", errors="replace")
    except OSError:
        return ""


def muse_command_lines():
    return [line for line in run(["pgrep", "-fl", "muse exec"]).splitlines() if "--workspace" in line]


def lane_state(config, lane, log_dir, commands):
    worktree = lane["worktree"]
    titles = lane.get("milestones", [])
    state = {
        "name": lane["name"],
        "slug": lane.get("slug", lane["name"].lower()),
        "branch": lane.get("branch", ""),
        "work_order": lane.get("work_order", ""),
        "review": lane.get("review", ""),
        "base": "",
        "exists": Path(worktree).is_dir(),
        "commits": [],
        "uncommitted": 0,
        "session_running": False,
        "progress": parse_progress(""),
        "loop": parse_loop_log(""),
        "milestones": [],
    }
    if state["exists"]:
        state["base"] = run(["git", "rev-parse", lane["base"]], cwd=worktree).strip()
        state["commits"] = git_log(worktree, f"{lane['base']}..HEAD")
        state["uncommitted"] = len(run(["git", "status", "--porcelain"], cwd=worktree).splitlines())
        report = Path(worktree) / config.get("report_dir", "") / lane.get("report", "")
        state["progress"] = parse_progress(read_text(report))
        state["session_running"] = any(f"--workspace {worktree} " in line + " " for line in commands)
    if lane.get("log"):
        log = Path(lane["log"])
        if not log.is_absolute() and log_dir:
            log = Path(log_dir) / log
        state["loop"] = parse_loop_log(read_text(log))
    position = milestone_in_work(state["progress"], len(titles))
    for index, title in enumerate(titles, start=1):
        if index < position:
            mark = "done"
        elif index == position:
            mark = "work"
        else:
            mark = "todo"
        state["milestones"].append({"id": f"M{index}", "title": title, "state": mark})
    state["position"] = position
    status = (state["progress"]["status"] or "").upper()
    if not state["exists"]:
        activity = "not started"
    elif status.startswith("DONE"):
        activity = "done"
    elif status.startswith("BLOCKED"):
        activity = "blocked"
    elif state["session_running"]:
        activity = "running"
    elif state["loop"]["finished"] or state["loop"]["stop_reason"]:
        activity = "stopped"
    else:
        activity = "between rounds"
    # A lane that left its loop is in the controller's hands: the lanes file
    # then names the phase ("review", "fix-up", "ready"), which the report
    # of the lane cannot know.
    state["activity"] = lane.get("phase") or activity
    return state


def collect(config, log_dir=None):
    repo = config["repo"]
    commands = muse_command_lines()
    # One thread per lane: each lane costs a few `git` processes, and on a
    # loaded host a process start is slow (measured 2026-10-12: 1 to 2 s per
    # lane at load 55, 7 s in sequence).
    with concurrent.futures.ThreadPoolExecutor(max_workers=max(1, len(config["lanes"]))) as pool:
        lanes = list(pool.map(lambda lane: lane_state(config, lane, log_dir, commands), config["lanes"]))
    branch = config["integration_branch"]
    bases = []
    for lane in lanes:
        if lane["base"]:
            stamp = run(["git", "log", "-1", "--format=%at", lane["base"]], cwd=repo).strip()
            if stamp.isdigit():
                bases.append((int(stamp), lane["base"]))
    integration = []
    if bases:
        oldest = min(bases)[1]
        integration = git_log(repo, f"{oldest}~1..{branch}", first_parent=True, limit=MAX_INTEGRATION_COMMITS)
        if not integration:  # the oldest base has no parent
            integration = git_log(repo, branch, first_parent=True, limit=MAX_INTEGRATION_COMMITS)
    try:
        load = [round(value, 1) for value in os.getloadavg()]
    except OSError:
        load = []
    return {
        "title": config.get("title", "Lanes"),
        "now": int(time.time()),
        "load": load,
        "cores": os.cpu_count() or 0,
        "sessions": len(commands),
        "integration": {
            "branch": branch,
            "head": run(["git", "rev-parse", branch], cwd=repo).strip(),
            "commits": integration,
        },
        "lanes": lanes,
    }


# --- server ---------------------------------------------------------------

class Cache:
    """The newest state snapshot. A request never waits for `git`: it gets
    the snapshot at hand, and a snapshot older than `seconds` starts one
    refresh in the background. Nothing runs while nobody asks."""

    def __init__(self, config, log_dir, seconds=3.0, reload=None):
        self.config, self.log_dir, self.seconds, self.reload = config, log_dir, seconds, reload
        self.lock = threading.Lock()
        self.stamp, self.body, self.refreshing = 0.0, None, False

    def refresh(self):
        try:
            if self.reload:  # an edit of the lanes file shows without a restart
                self.config = self.reload()
            body = json.dumps(collect(self.config, self.log_dir)).encode("utf-8")
        except Exception as error:  # keep serving the last snapshot
            print(f"lane dashboard: refresh failed: {error}", file=sys.stderr, flush=True)
            body = None
        with self.lock:
            if body is not None:
                self.body, self.stamp = body, time.monotonic()
            self.refreshing = False

    def get(self):
        with self.lock:
            first = self.body is None
            stale = time.monotonic() - self.stamp > self.seconds
            start = (first or stale) and not self.refreshing
            if start:
                self.refreshing = True
        if first and start:
            self.refresh()
        elif start:
            threading.Thread(target=self.refresh, daemon=True).start()
        with self.lock:
            return self.body or b"{}"


def make_server(config, log_dir, port, reload=None):
    cache = Cache(config, log_dir, reload=reload)

    class Handler(BaseHTTPRequestHandler):
        def log_message(self, *_):  # keep the terminal quiet
            pass

        def send(self, code, kind, body):
            self.send_response(code)
            self.send_header("Content-Type", kind)
            self.send_header("Content-Length", str(len(body)))
            self.send_header("Cache-Control", "no-store")
            self.end_headers()
            self.wfile.write(body)

        def do_GET(self):
            port_now = self.server.server_address[1]
            # Only this page may talk to the server: the Host check stops DNS
            # rebinding from another site.
            if self.headers.get("Host") not in (f"127.0.0.1:{port_now}", f"localhost:{port_now}"):
                self.send(403, "text/plain; charset=utf-8", b"unexpected Host header")
                return
            path = self.path.split("?", 1)[0]
            if path == "/":
                self.send(200, "text/html; charset=utf-8", (HERE / "index.html").read_bytes())
            elif path == "/api/state":
                self.send(200, "application/json; charset=utf-8", cache.get())
            else:
                self.send(404, "text/plain; charset=utf-8", b"not found")

    return ThreadingHTTPServer(("127.0.0.1", port), Handler)


def load_config(path):
    config = json.loads(Path(path).read_text("utf-8"))
    for key in ("repo", "integration_branch", "lanes"):
        if key not in config:
            raise ValueError(f"{path}: missing key {key!r}")
    return config


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    commands = parser.add_subparsers(dest="command", required=True)
    for name in ("serve", "state"):
        sub = commands.add_parser(name)
        sub.add_argument("--config", required=True, help="the lanes file (JSON)")
        sub.add_argument("--log-dir", help="directory of the loop logs named in the lanes file")
        if name == "serve":
            sub.add_argument("--port", type=int, default=8766)
            sub.add_argument("--no-open", action="store_true", help="do not open the browser")
    args = parser.parse_args(argv)
    try:
        config = load_config(args.config)
    except ValueError as error:
        raise SystemExit(str(error))
    if args.command == "state":
        json.dump(collect(config, args.log_dir), sys.stdout, indent=1)
        print()
        return 0
    server = make_server(config, args.log_dir, args.port, reload=lambda: load_config(args.config))
    url = f"http://127.0.0.1:{server.server_address[1]}/"
    print(f"Lane dashboard: {url}  (read-only; Ctrl-C stops)", flush=True)
    if not args.no_open:
        webbrowser.open(url)
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        pass
    return 0


if __name__ == "__main__":
    sys.exit(main())
