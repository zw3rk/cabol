#!/usr/bin/env python3
"""Bounded Midnight cleanup workflow; native Luna workers author in isolation.

Controller stages: snapshot, verify-recovery, retire, finish. Agent identities,
commits and integration results are recorded in RESULT.json between stages.
No model, compiler or network execution is hidden in this driver.
"""

import argparse
import hashlib
import json
import os
from pathlib import Path
import re
import stat
import subprocess
import sys
import time


HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
INPUT = HERE / "INPUT.json"
RESULT = HERE / "RESULT.json"
ACCEPTED_PLAN = "5202cef3d7b2b609fc4a155d7f1a85d8be4e04fa257f0a3d06c3c334e851f0de"
ACCEPTED_INPUT = "cf64b7f37bb7bdf494b79716207fb4e608c581d46f7f26ff02b6b63f31f83eb9"
OPERATIONS = ("MERGE_HEAD", "CHERRY_PICK_HEAD", "REVERT_HEAD", "rebase-merge",
              "rebase-apply", "sequencer", "index.lock")


def run(argv, cwd=ROOT, timeout=45, check=True):
    result = subprocess.run(argv, cwd=cwd, capture_output=True, timeout=timeout)
    if check and result.returncode:
        raise RuntimeError(f"command failed {argv!r}: {result.stderr.decode(errors='replace')[:600]}")
    return result


def git(*args, cwd=ROOT, timeout=45, check=True):
    return run(["git", *args], cwd, timeout, check)


def digest(data):
    return hashlib.sha256(data).hexdigest()


def regular_bytes(path):
    """Do not open a symlink in place of a recorded public regular file."""
    path = Path(path)
    for parent in path.absolute().parents:
        if parent.is_symlink():
            raise RuntimeError(f"symlinked source parent: {parent}")
    before = path.lstat()
    if not stat.S_ISREG(before.st_mode):
        raise RuntimeError(f"not a regular file: {path}")
    fd = os.open(path, os.O_RDONLY | os.O_NOFOLLOW)
    with os.fdopen(fd, "rb") as stream:
        opened = os.fstat(stream.fileno())
        if (opened.st_dev, opened.st_ino) != (before.st_dev, before.st_ino):
            raise RuntimeError(f"file replaced during open: {path}")
        contents = stream.read()
    after = path.lstat()
    if (before.st_dev, before.st_ino, before.st_size, before.st_mtime_ns,
        before.st_ctime_ns) != (after.st_dev, after.st_ino, after.st_size,
                               after.st_mtime_ns, after.st_ctime_ns):
        raise RuntimeError(f"file changed while reading: {path}")
    return contents


def read_json(path):
    return json.loads(regular_bytes(path))


def save(result):
    pending = RESULT.with_suffix(".pending")
    pending.write_text(json.dumps(result, indent=2) + "\n")
    pending.replace(RESULT)


def inputs():
    if digest(regular_bytes(HERE / "PLAN.md")) != ACCEPTED_PLAN:
        raise RuntimeError("plan differs from Astra's accepted version")
    if digest(regular_bytes(INPUT)) != ACCEPTED_INPUT:
        raise RuntimeError("input differs from Astra's accepted scope")
    review = regular_bytes(HERE / "ASTRA-REVIEW.md").decode()
    if ACCEPTED_PLAN not in review or ACCEPTED_INPUT not in review:
        raise RuntimeError("accepted review does not bind plan and input")
    if "ACCEPT" not in review or "gpt-6-astra" not in review:
        raise RuntimeError("actual Astra acceptance missing")
    data = read_json(INPUT)
    assert data["repo"] == str(ROOT)
    assert len(data["worktrees"]) == 98 and len(data["branches"]) == 103
    assert len({w["path"] for w in data["worktrees"]}) == 98
    assert len({b["name"] for b in data["branches"]}) == 103
    assert not ({w["path"] for w in data["worktrees"]} & set(data["excluded_worktrees"]))
    return data


def operation_guard(cwd):
    for name in OPERATIONS:
        value = git("rev-parse", "--git-path", name, cwd=cwd).stdout.decode().strip()
        path = Path(value)
        if not path.is_absolute():
            path = Path(cwd) / path
        if path.exists() or path.is_symlink():
            raise RuntimeError(f"in-progress Git operation: {path}")


def refs():
    output = git("for-each-ref", "--format=%(refname)%09%(objectname)").stdout.decode()
    return dict(line.split("\t", 1) for line in output.splitlines())


def registrations():
    output = git("worktree", "list", "--porcelain").stdout.decode()
    trees = {}
    for block in output.strip().split("\n\n"):
        row = {}
        for line in block.splitlines():
            key, _, value = line.partition(" ")
            row[key] = value or True
        trees[row["worktree"]] = row
    return trees


def file_state(cwd):
    def listing(*args):
        return sorted(p for p in git("ls-files", *args, "-z", cwd=cwd).stdout.decode().split("\0") if p)
    return {
        "porcelain": git("status", "--porcelain=v1", "-z", "--untracked-files=all", cwd=cwd).stdout.decode(),
        "untracked": listing("--others", "--exclude-standard"),
        "ignored": listing("--others", "--ignored", "--exclude-standard"),
    }


def cache_path(path):
    parts = Path(path).parts
    return bool(parts) and (parts[0] in ("_build", "_build_midnight", ".direnv",
        "node_modules", ".pytest_cache", ".mypy_cache") or
        ("__pycache__" in parts and parts[-1].endswith(".pyc")))


def active_cwds():
    """One bounded process inventory; failing it cannot establish inactivity."""
    result = run(["lsof", "-d", "cwd", "-Fn"], timeout=30, check=False)
    if result.returncode not in (0, 1) or not result.stdout:
        raise RuntimeError("could not establish process cwd inventory")
    return {line[1:] for line in result.stdout.decode(errors="replace").splitlines() if line.startswith("n")}


def activity_guard(path, current_cwds):
    root = str(path).rstrip("/")
    used = sorted(p for p in current_cwds if p == root or p.startswith(root + "/"))
    if used:
        raise RuntimeError(f"active process cwd uses candidate: {used[0]}")


def snapshot(data):
    if RESULT.exists():
        state = read_json(RESULT)
        if state["accepted_plan_sha256"] != ACCEPTED_PLAN or state["accepted_input_sha256"] != ACCEPTED_INPUT:
            raise RuntimeError("existing workflow has different scope")
        if state["phases"].get("snapshot") == "complete":
            for row in state["archives"]:
                assert refs().get(row["ref"]) == row["sha"]
            print("snapshot already established; existing results retained")
            return
    else:
        operation_guard(ROOT)
        state = {
        "schema": "cabol-midnight-cleanup-result-v1", "started_at": time.time(),
        "accepted_plan_sha256": ACCEPTED_PLAN, "accepted_input_sha256": ACCEPTED_INPUT,
        "astra_review_sha256": digest(regular_bytes(HERE / "ASTRA-REVIEW.md")),
        "reviewer": "gpt-6-astra", "integration_before": git("rev-parse", "HEAD").stdout.decode().strip(),
        "unrelated_refs_before": refs(), "worktrees_before_count": len(registrations()),
        "archives": [], "workers": [], "recovered": [], "retired_worktrees": [],
        "retired_branches": [], "retained": [], "phases": {"snapshot": "running"},
        }
        save(state)
    for row in data["branches"]:
        archive = "refs/archive/midnight/20261013/" + row["name"]
        current = refs()
        if archive in current and current[archive] != row["sha"]:
            raise RuntimeError(f"conflicting existing archive: {archive}")
        if archive not in current:
            git("update-ref", archive, row["sha"], "0" * 40)
        assert refs()[archive] == row["sha"]
        if not any(r["ref"] == archive for r in state["archives"]):
            state["archives"].append({"branch": row["name"], "sha": row["sha"], "ref": archive})
        save(state)
    state["execution_worktrees"] = []
    registered = registrations()
    for row in data["worktrees"]:
        actual = registered.get(row["path"])
        if actual is None:
            state["retained"].append({"path": row["path"], "reason": "not registered at snapshot"})
            continue
        state["execution_worktrees"].append({**row, "registration": actual,
                                             "files": file_state(row["path"])})
    state["phases"]["snapshot"] = "complete"
    save(state)
    print(f"snapshot complete: {len(state['archives'])} exact archive refs")


def committed_bytes(path):
    path = str(path)
    if Path(path).is_absolute() or ".." in Path(path).parts:
        raise RuntimeError("destination must be repository-relative")
    return git("show", "HEAD:" + path).stdout


def verify_recovery(data):
    state = read_json(RESULT)
    for row in data["missing_records"]:
        original = git("show", row["commit"] + ":" + row["path"]).stdout
        assert digest(original) == row["sha256"]
        assert committed_bytes(row["path"]) == original
    for row in data["untracked_records"]:
        assert digest(committed_bytes(row["path"])) == row["sha256"], row["path"]
    manifest = read_json(HERE / "RECOVERY.json")
    for row in manifest["files"]:
        actual = committed_bytes(row["destination"])
        assert digest(actual) == row["sha256"], row["destination"]
        if row.get("source_commit"):
            original = git("show", row["source_commit"] + ":" + row["source_path"]).stdout
        else:
            original = regular_bytes(row["source"])
        assert actual == original, row["destination"]
    state["recovered"] = manifest["files"]
    state["phases"]["recovery"] = "verified-integrated"
    state["integration_recovery_verified"] = git("rev-parse", "HEAD").stdout.decode().strip()
    save(state)
    print(f"verified committed recovery: {len(manifest['files'])} originals and all22 untracked comparisons")


def retained(state, key, reason):
    if not any(r.get("path", r.get("branch")) == key for r in state["retained"]):
        state["retained"].append({"path": key, "reason": str(reason)})
    save(state)
    print(f"retained {Path(key).name}: {reason}")


def retire(data):
    state = read_json(RESULT)
    if state["phases"].get("recovery") != "verified-integrated":
        raise RuntimeError("recovery has not been verified in integration")
    operation_guard(ROOT)
    original_files = {}
    for row in data["untracked_records"]:
        original_files[(row["worktree"], row["path"])] = row
    known_links = {(r["worktree"], r["path"]): r["target"] for r in data["known_output_links"]}
    snapshots = {r["path"]: r for r in state["execution_worktrees"]}
    completed = set(state["retired_worktrees"])
    for row in data["worktrees"]:
        path = Path(row["path"])
        if str(path) in completed:
            assert str(path) not in registrations(), f"retired path registered again: {path}"
            continue
        try:
            actual = registrations().get(str(path))
            expected = snapshots.get(str(path))
            if not actual or not expected:
                raise RuntimeError("registration or execution snapshot missing")
            assert actual.get("branch") == "refs/heads/" + row["branch"]
            assert actual.get("HEAD") == row["sha"]
            assert "locked" not in actual
            assert not path.is_symlink()
            operation_guard(path)
            activity_guard(path, active_cwds())
            fresh = file_state(path)
            if fresh != expected["files"]:
                raise RuntimeError("working/ignored state changed since execution snapshot")
            if any(entry[:2] != "??" for entry in fresh["porcelain"].split("\0") if entry):
                raise RuntimeError("tracked working or index edits")
            for name in fresh["ignored"]:
                mode = (path / name).lstat().st_mode
                if not (stat.S_ISREG(mode) or stat.S_ISLNK(mode)):
                    raise RuntimeError(f"unexpected special file: {name}")
                if cache_path(name):
                    continue
                target = known_links.get((str(path), name))
                file = path / name
                if not target or not file.is_symlink() or os.readlink(file) != target:
                    raise RuntimeError(f"unknown ignored file/link: {name}")
            for name in fresh["untracked"]:
                record = original_files.get((str(path), name))
                if not record:
                    raise RuntimeError(f"unknown untracked file: {name}")
                contents = regular_bytes(path / name)
                if digest(contents) != record["sha256"] or contents != committed_bytes(name):
                    raise RuntimeError(f"source/destination differs before unlink: {name}")
                (path / name).unlink()
                state.setdefault("verified_source_unlinks", []).append({"worktree": str(path), "path": name, "sha256": record["sha256"]})
                expected["files"]["untracked"].remove(name)
                expected["files"]["porcelain"] = expected["files"]["porcelain"].replace("?? " + name + "\0", "")
                save(state)
            final = file_state(path)
            if final["porcelain"] or final["untracked"] or final["ignored"] != fresh["ignored"]:
                raise RuntimeError("new working or ignored files appeared before removal")
            for name in final["ignored"]:
                if not cache_path(name):
                    file = path / name
                    if not file.is_symlink() or os.readlink(file) != known_links[(str(path), name)]:
                        raise RuntimeError("output link changed before removal")
            operation_guard(path)
            activity_guard(path, active_cwds())
            current = registrations().get(str(path))
            if current != actual:
                raise RuntimeError("registration changed before removal")
            git("worktree", "remove", str(path), timeout=120)
            assert str(path) not in registrations()
            state["retired_worktrees"].append(str(path))
            save(state)
            print(f"retired worktree {len(state['retired_worktrees'])}/98: {path.name}", flush=True)
        except (AssertionError, OSError, RuntimeError, subprocess.TimeoutExpired) as error:
            retained(state, str(path), error or "guard assertion failed")
    keep_legacy = {"feature/midnight-zkir-field-vector-index", "feature/midnight-zkir-direct-handoff-replay", "feature/midnight-zkir-integrated-next"}
    for row in data["branches"]:
        name = row["name"]
        ref = "refs/heads/" + name
        archive = "refs/archive/midnight/20261013/" + name
        if name in keep_legacy:
            continue
        current = refs()
        if name in state["retired_branches"]:
            assert ref not in current, f"retired ref recreated: {ref}"
            continue
        if ref in {r.get("branch") for r in registrations().values()}:
            retained(state, name, "still checked out in retained worktree")
            continue
        if current.get(ref) != row["sha"] or current.get(archive) != row["sha"]:
            retained(state, name, "branch or archive differs from reviewed tip")
            continue
        git("update-ref", "-d", ref, row["sha"])
        assert ref not in refs()
        state["retired_branches"].append(name)
        save(state)
    state["phases"]["retirement"] = "complete-with-exceptions" if state["retained"] else "complete"
    save(state)
    print(f"retirement: {len(state['retired_worktrees'])} worktrees, {len(state['retired_branches'])} branch names; {len(state['retained'])} retention records")


def finish(data):
    state = read_json(RESULT)
    current = refs()
    for row in state["archives"]:
        assert current.get(row["ref"]) == row["sha"]
    for path in state["retired_worktrees"]:
        assert path not in registrations()
    verify_recovery(data)
    state = read_json(RESULT)
    state["integration_after"] = git("rev-parse", "HEAD").stdout.decode().strip()
    state["worktrees_after_count"] = len(registrations())
    allowed = {"refs/heads/" + b["name"] for b in data["branches"]}
    allowed.add("refs/heads/integration/corpus-idiomatic-translation-20260917")
    state["other_ref_changes_observed"] = [ref for ref, oid in state["unrelated_refs_before"].items()
        if ref not in allowed and current.get(ref) != oid]
    state["finished_at"] = time.time()
    state["phases"]["finish"] = "complete"
    save(state)
    print("final archive, committed-byte and registry checks passed")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("phase", choices=("snapshot", "verify-recovery", "retire", "finish"))
    args = parser.parse_args()
    data = inputs()
    {"snapshot": snapshot, "verify-recovery": verify_recovery,
     "retire": retire, "finish": finish}[args.phase](data)


if __name__ == "__main__":
    try:
        main()
    except Exception as error:
        print(f"workflow stopped: {error}", file=sys.stderr)
        raise SystemExit(1)
