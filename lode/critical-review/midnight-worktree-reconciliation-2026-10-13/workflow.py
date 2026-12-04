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
ACCEPTED_PLAN = "5efc55219363c2b34370e793dbe9039bb4576af8469346010d47f77a9bdff25b"
ACCEPTED_INPUT = "cf64b7f37bb7bdf494b79716207fb4e608c581d46f7f26ff02b6b63f31f83eb9"
REVIEW = HERE / "WORKFLOW-REVIEW.json"
CACHE_ARCHIVE = ROOT.parent / "cabol-midnight-archive-20261013" / "ignored"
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


def require(condition, message):
    if not condition:
        raise RuntimeError(message)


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
    require(data["repo"] == str(ROOT), "wrong repository")
    require(len(data["worktrees"]) == 98 and len(data["branches"]) == 103, "wrong scope count")
    require(len({w["path"] for w in data["worktrees"]}) == 98, "duplicate worktree")
    require(len({b["name"] for b in data["branches"]}) == 103, "duplicate branch")
    require(not ({w["path"] for w in data["worktrees"]} & set(data["excluded_worktrees"])), "excluded worktree selected")
    return data


def reviewed_state():
    approval = read_json(REVIEW)
    require(approval.get("verdict") == "ACCEPT" and approval.get("reviewer") == "gpt-6-astra", "driver acceptance missing")
    for key, path in (("plan_sha256", HERE / "PLAN.md"), ("input_sha256", INPUT),
                      ("workflow_sha256", HERE / "workflow.py")):
        require(approval.get(key) == digest(regular_bytes(path)), "review binding differs: " + key)
    state = read_json(RESULT)
    require(state["accepted_plan_sha256"] == ACCEPTED_PLAN and state["accepted_input_sha256"] == ACCEPTED_INPUT, "state scope differs")
    require(state["phases"].get("snapshot") == "complete", "snapshot incomplete")
    require(state.get("workflow_review_sha256") == digest(regular_bytes(REVIEW)), "state review receipt differs")
    require(state.get("astra_review_sha256") == digest(regular_bytes(HERE / "ASTRA-REVIEW.md")), "plan review receipt differs")
    require(len(state["archives"]) == 103, "archive receipt incomplete")
    for row in state["archives"]:
        require(refs().get(row["ref"]) == row["sha"], "archive changed: " + row["ref"])
    return state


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


def cache_root(path):
    parts = Path(path).parts
    if parts and parts[0] in ("_build", "_build_midnight", ".direnv", "node_modules", ".pytest_cache", ".mypy_cache"):
        return parts[0]
    if "__pycache__" in parts:
        return str(Path(*parts[:parts.index("__pycache__") + 1]))
    return None


def active_files(data, state):
    """Cover cwd, txt and open files; unrelated SMB warnings have explicit scope."""
    result = run(["/usr/sbin/lsof", "-n", "-P", "-Fpn"], timeout=30, check=False)
    require(result.returncode == 0 and result.stdout, "process/open-file inventory failed")
    warning = result.stderr.decode(errors="strict")
    if warning:
        match = re.fullmatch(r'lsof: WARNING: can\x27t stat\(\) smbfs file system ([^\n]+)\n\s+Output information may be incomplete\.\n\s+assuming "dev=(\d+)" from mount table\n', warning)
        require(match is not None, "unexpected incomplete process inventory")
        mount, device = match.group(1), int(match.group(2))
        devices = {device, int(match.group(2), 16)}
        for row in data["worktrees"]:
            path = Path(row["path"])
            require(str(path) != mount and not str(path).startswith(mount.rstrip("/") + "/"), "warning covers candidate mount")
            if path.exists():
                require(path.stat().st_dev not in devices, "warning covers candidate filesystem")
        state["process_inventory_exclusion"] = {"filesystem": "unrelated inaccessible smbfs", "reported_device": device, "candidate_devices_distinct_in_decimal_and_hex": True}
        save(state)
    lines = result.stdout.decode(errors="strict").splitlines()
    require(any(line.startswith("p") for line in lines) and any(line.startswith("n/") for line in lines), "malformed process inventory")
    return {line[1:] for line in lines if line.startswith("n/")}


def activity_guard(path, current_files):
    root = str(path).rstrip("/")
    used = sorted(p for p in current_files if p == root or p.startswith(root + "/"))
    if used:
        raise RuntimeError(f"active process cwd/executable/open file uses candidate: {used[0]}")


def snapshot(data):
    if RESULT.exists():
        state = read_json(RESULT)
        if state["accepted_plan_sha256"] != ACCEPTED_PLAN or state["accepted_input_sha256"] != ACCEPTED_INPUT:
            raise RuntimeError("existing workflow has different scope")
        if state["phases"].get("snapshot") == "complete":
            for row in state["archives"]:
                require(refs().get(row["ref"]) == row["sha"], "archive changed")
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
        require(refs()[archive] == row["sha"], "archive creation did not verify")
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


def recovery_check(data, state):
    for row in data["missing_records"]:
        original = git("show", row["commit"] + ":" + row["path"]).stdout
        require(digest(original) == row["sha256"], "historical blob changed")
        require(committed_bytes(row["path"]) == original, "historical destination differs")
    for row in data["untracked_records"]:
        require(digest(committed_bytes(row["path"])) == row["sha256"], "untracked destination differs: " + row["path"])
    manifest = read_json(HERE / "RECOVERY.json")
    seal = digest(regular_bytes(HERE / "RECOVERY.json"))
    if state.get("recovery_manifest_sha256"):
        require(state["recovery_manifest_sha256"] == seal, "recovery manifest changed after sealing")
    unlinks = {(r["worktree"], r["path"], r["sha256"]) for r in state.get("verified_source_unlinks", [])}
    intents = {(r["worktree"], r["path"], r["sha256"]) for r in state.get("source_unlink_intents", [])}
    allowed = {(r["worktree"], r["path"], r["sha256"]) for r in data["untracked_records"]}
    for row in manifest["files"]:
        actual = committed_bytes(row["destination"])
        require(digest(actual) == row["sha256"] and len(actual) == row["bytes"], "committed recovery differs: " + row["destination"])
        if row.get("source_commit"):
            original = git("show", row["source_commit"] + ":" + row["source_path"]).stdout
        elif re.fullmatch(r"[0-9a-f]{9,40}:.+", row["source"]):
            original = git("show", row["source"]).stdout
        else:
            source = Path(row["source"])
            if not source.exists() and not source.is_symlink():
                keys = [key for key in allowed & (unlinks | intents) if str(Path(key[0]) / key[1]) == str(source) and key[2] == row["sha256"]]
                require(len(keys) == 1 and state.get("recovery_manifest_sha256") == seal, "unrecorded missing recovery source: " + str(source))
                if keys[0] not in unlinks:
                    key = keys[0]
                    state.setdefault("verified_source_unlinks", []).append({"worktree": key[0], "path": key[1], "sha256": key[2]})
                continue
            original = regular_bytes(source)
        require(actual == original, "source/destination differs: " + row["destination"])
    state["recovered"] = manifest["files"]
    state["recovery_manifest_sha256"] = seal
    return manifest


def verify_recovery(data):
    state = reviewed_state()
    manifest = recovery_check(data, state)
    state["phases"]["recovery"] = "verified-integrated"
    state["integration_recovery_verified"] = git("rev-parse", "HEAD").stdout.decode().strip()
    save(state)
    print(f"verified committed recovery: {len(manifest['files'])} originals and all22 untracked comparisons")


def no_symlink_parents(path):
    for parent in Path(path).absolute().parents:
        require(not parent.is_symlink(), "symlinked parent: " + str(parent))


def cache_roots(names):
    roots = {cache_root(name) for name in names if cache_root(name)}
    return sorted(root for root in roots if not any(root.startswith(other + "/") for other in roots if other != root))


def preserve_cache(path, relative, state, expected):
    source = path / relative
    target = CACHE_ARCHIVE / path.name / relative
    no_symlink_parents(source)
    no_symlink_parents(target)
    records = state.setdefault("cache_preservations", [])
    record = next((r for r in records if r["source"] == str(source)), None)
    if record:
        require(not source.exists() and not source.is_symlink(), "cache source reappeared or pending move unresolved")
        mode = target.lstat()
        require(stat.S_ISDIR(mode.st_mode) and [mode.st_dev, mode.st_ino] == record["device_inode"], "archive cache replaced")
    else:
        require(not target.exists() and not target.is_symlink(), "cache archive collision")
        mode = source.lstat()
        require(stat.S_ISDIR(mode.st_mode), "cache root is not actual directory")
        target.parent.mkdir(parents=True, mode=0o700, exist_ok=True)
        no_symlink_parents(target)
        for parent in (CACHE_ARCHIVE.parent, CACHE_ARCHIVE, CACHE_ARCHIVE / path.name):
            parent.chmod(0o700)
        require(target.parent.stat().st_dev == mode.st_dev, "cross-device cache archive")
        record = {"source": str(source), "archive": str(target), "device_inode": [mode.st_dev, mode.st_ino], "status": "rename-intent"}
        records.append(record)
        save(state)
        now = source.lstat()
        require((now.st_dev, now.st_ino, now.st_mtime_ns, now.st_ctime_ns) == (mode.st_dev, mode.st_ino, mode.st_mtime_ns, mode.st_ctime_ns), "cache root changed before rename")
        os.rename(source, target)
        after = target.lstat()
        require(stat.S_ISDIR(after.st_mode) and [after.st_dev, after.st_ino] == record["device_inode"], "cache rename identity differs")
    record["status"] = "preserved"
    expected["files"]["ignored"] = [n for n in expected["files"]["ignored"] if n != relative and not n.startswith(relative + "/")]
    save(state)


def archive_guard(row):
    archive = "refs/archive/midnight/20261013/" + row["branch"]
    require(refs().get(archive) == row["sha"], "worktree tip archive changed")


def retirement_preconditions(data):
    state = reviewed_state()
    require(state["phases"].get("recovery") == "verified-integrated", "recovery not integrated")
    recovery_check(data, state)
    operation_guard(ROOT)
    save(state)
    return state


def retained(state, key, reason):
    if not any(r.get("path", r.get("branch")) == key for r in state["retained"]):
        state["retained"].append({"path": key, "reason": str(reason)})
    save(state)
    print(f"retained {Path(key).name}: {reason}")


def retire(data):
    state = retirement_preconditions(data)
    original_files = {}
    for row in data["untracked_records"]:
        original_files[(row["worktree"], row["path"])] = row
    known_links = {(r["worktree"], r["path"]): r["target"] for r in data["known_output_links"]}
    snapshots = {r["path"]: r for r in state["execution_worktrees"]}
    completed = set(state["retired_worktrees"])
    for row in data["worktrees"]:
        path = Path(row["path"])
        if str(path) in completed:
            require(str(path) not in registrations(), f"retired path registered again: {path}")
            continue
        try:
            archive_guard(row)
            actual = registrations().get(str(path))
            expected = snapshots.get(str(path))
            if str(path) in state.get("pending_worktree_removals", []) and not actual and not path.exists():
                state["retired_worktrees"].append(str(path))
                save(state)
                continue
            if not actual or not expected:
                raise RuntimeError("registration or execution snapshot missing")
            require(actual.get("branch") == "refs/heads/" + row["branch"], "branch changed")
            require(actual.get("HEAD") == row["sha"], "HEAD changed")
            require("locked" not in actual, "worktree locked")
            require(not path.is_symlink(), "worktree root symlink")
            operation_guard(path)
            activity_guard(path, active_files(data, state))
            for move in state.get("cache_preservations", []):
                if str(Path(move["source"]).parent) == str(path) or str(move["source"]).startswith(str(path) + "/"):
                    if move["status"] == "rename-intent" and not Path(move["source"]).exists():
                        preserve_cache(path, str(Path(move["source"]).relative_to(path)), state, expected)
            for pending in state.get("source_unlink_intents", []):
                if pending["worktree"] == str(path) and not (path / pending["path"]).exists():
                    require(not (path / pending["path"]).is_symlink(), "source became symlink")
                    require(digest(committed_bytes(pending["path"])) == pending["sha256"], "pending unlink destination differs")
                    if pending not in state.get("verified_source_unlinks", []):
                        state.setdefault("verified_source_unlinks", []).append(pending)
                    if pending["path"] in expected["files"]["untracked"]:
                        expected["files"]["untracked"].remove(pending["path"])
                        expected["files"]["porcelain"] = expected["files"]["porcelain"].replace("?? " + pending["path"] + "\0", "")
                        save(state)
            fresh = file_state(path)
            if fresh != expected["files"]:
                raise RuntimeError("working/ignored state changed since execution snapshot")
            if any(entry[:2] != "??" for entry in fresh["porcelain"].split("\0") if entry):
                raise RuntimeError("tracked working or index edits")
            for name in fresh["ignored"]:
                mode = (path / name).lstat().st_mode
                if not (stat.S_ISREG(mode) or stat.S_ISLNK(mode)):
                    raise RuntimeError(f"unexpected special file: {name}")
                if cache_root(name):
                    continue
                target = known_links.get((str(path), name))
                file = path / name
                if not target or not file.is_symlink() or os.readlink(file) != target:
                    raise RuntimeError(f"unknown ignored file/link: {name}")
            for relative in cache_roots(fresh["ignored"]):
                require(file_state(path) == expected["files"], "state changed before cache preservation")
                archive_guard(row)
                preserve_cache(path, relative, state, expected)
            for name in fresh["untracked"]:
                record = original_files.get((str(path), name))
                if not record:
                    raise RuntimeError(f"unknown untracked file: {name}")
                contents = regular_bytes(path / name)
                if digest(contents) != record["sha256"] or contents != committed_bytes(name):
                    raise RuntimeError(f"source/destination differs before unlink: {name}")
                require(file_state(path) == expected["files"], "state changed before source unlink")
                archive_guard(row)
                intent = {"worktree": str(path), "path": name, "sha256": record["sha256"]}
                state.setdefault("source_unlink_intents", []).append(intent)
                save(state)
                require(regular_bytes(path / name) == contents, "source changed before unlink")
                (path / name).unlink()
                state.setdefault("verified_source_unlinks", []).append(intent)
                expected["files"]["untracked"].remove(name)
                expected["files"]["porcelain"] = expected["files"]["porcelain"].replace("?? " + name + "\0", "")
                save(state)
            final = file_state(path)
            if final["porcelain"] or final["untracked"] or final["ignored"] != expected["files"]["ignored"]:
                raise RuntimeError("new working or ignored files appeared before removal")
            for name in final["ignored"]:
                file = path / name
                require(file.is_symlink() and os.readlink(file) == known_links.get((str(path), name)), "unknown ignored file or output link changed")
            operation_guard(path)
            activity_guard(path, active_files(data, state))
            current = registrations().get(str(path))
            if current != actual:
                raise RuntimeError("registration changed before removal")
            archive_guard(row)
            require(file_state(path) == final, "files changed before Git removal")
            state.setdefault("pending_worktree_removals", []).append(str(path))
            save(state)
            git("worktree", "remove", str(path), timeout=120)
            require(str(path) not in registrations(), "removed worktree still registered")
            state["retired_worktrees"].append(str(path))
            save(state)
            print(f"retired worktree {len(state['retired_worktrees'])}/98: {path.name}", flush=True)
        except (OSError, RuntimeError, subprocess.TimeoutExpired) as error:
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
            require(ref not in current, f"retired ref recreated: {ref}")
            continue
        if name in state.get("pending_branch_deletions", []) and ref not in current:
            require(current.get(archive) == row["sha"], "pending deletion archive differs")
            state["retired_branches"].append(name)
            save(state)
            continue
        if ref in {r.get("branch") for r in registrations().values()}:
            retained(state, name, "still checked out in retained worktree")
            continue
        if current.get(ref) != row["sha"] or current.get(archive) != row["sha"]:
            retained(state, name, "branch or archive differs from reviewed tip")
            continue
        if git("symbolic-ref", "-q", ref, check=False).returncode != 1:
            retained(state, name, "symbolic or unreadable branch ref")
            continue
        operation_guard(ROOT)
        state.setdefault("pending_branch_deletions", []).append(name)
        save(state)
        require(refs().get(archive) == row["sha"], "archive changed before deletion")
        git("update-ref", "--no-deref", "-d", ref, row["sha"])
        require(ref not in refs(), "deleted ref still exists")
        state["retired_branches"].append(name)
        save(state)
    state["phases"]["retirement"] = "complete-with-exceptions" if state["retained"] else "complete"
    save(state)
    print(f"retirement: {len(state['retired_worktrees'])} worktrees, {len(state['retired_branches'])} branch names; {len(state['retained'])} retention records")


def finish(data):
    state = retirement_preconditions(data)
    require(state["phases"].get("retirement") in ("complete", "complete-with-exceptions"), "retirement incomplete")
    current = refs()
    for row in state["archives"]:
        require(current.get(row["ref"]) == row["sha"], "archive differs")
    for path in state["retired_worktrees"]:
        require(path not in registrations(), "retired worktree registered")
    for row in state.get("cache_preservations", []):
        mode = Path(row["archive"]).lstat()
        require(stat.S_ISDIR(mode.st_mode) and [mode.st_dev, mode.st_ino] == row["device_inode"], "cache archive identity differs")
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
