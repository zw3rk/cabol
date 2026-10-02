#!/usr/bin/env python3
"""Build, parse, and verify bounded Blaster proof provenance records."""
from __future__ import annotations

import argparse
import functools
import hashlib
import json
import os
import re
import shutil
import stat
import subprocess
import sys
from pathlib import Path
from typing import Any

STAMP_PREFIX = "CABOL_BLASTER_PROVENANCE_V1 "
STAMP_SCHEMA = "cabol.blaster.provenance/v1"
COMPLETION_PREFIX = "CABOL_BLASTER_COMPLETION_V1 "
COMPLETION_SCHEMA = "cabol.blaster.proof-completion/v1"
HEX_SHA256 = re.compile(r"[0-9a-f]{64}\Z")
HEX_REVISION = re.compile(r"[0-9a-f]{40}\Z")

# interfaces-freeze v1.1 §1: the stamp seals the tooling that produced the run.
RUNNER_SCRIPT_NAME = "run_blaster_manifest.sh"
PROVENANCE_SCRIPT_NAME = "blaster_provenance.py"
SCRIPT_DIR = Path(__file__).resolve().parent
GENERATOR_REVISION_PATHS = (
    "Makefile",
    "scripts",
    "src",
    "test",
    "flake.nix",
    "flake.lock",
    # The evidence area is campaign OUTPUT, not proof-input dirtiness: rows
    # publish receipts/archives under test/blaster_evidence/ during the
    # campaign, which would otherwise dirty every later row's stamp
    # (Wave-H pass-3 finding: rows 2+ sealed dirty=true).
    ":(exclude)test/blaster_evidence",
)

# interfaces-freeze v1.1 §3.1: the only UniversalLift evidence target.
UNIVERSAL_LIFT_TARGET = "CabolBlaster.UniversalLift"

# interfaces-freeze v1.1 §3 per-bank required deep-pin module set. A missing
# required module fails closed (Muse G1 P2-6); the closureDigest covers
# exactly these modules.
DEEP_PIN_BANKS: dict[str, tuple[str, ...]] = {
    "01": (
        "PinnedConversion",
        "PreparedDeep",
        "PreparedComposed",
        "PropSpecDeep",
        "PropSpecDeepNC",
        "TheoremsDeep",
        "PinSpec",
        "Lift",
        "LiftKernel",
        "LiftObs",
        "UniversalLift",
    ),
    "04": (
        "PinnedConversion",
        "PreparedDeep",
        "PropSpecDeep",
        "PropSpecDeepNC",
        "TheoremsDeep",
        "PinSpec",
        "Lift",
        "UniversalLift",
    ),
    "05": (
        "PinnedConversion",
        "PreparedDeep",
        "PropSpecDeep",
        "PropSpecDeepNC",
        "TheoremsDeep",
        "PinSpec",
        "Lift",
        "UniversalLift",
    ),
    "07": (
        "PinnedConversion",
        "PreparedDeep",
        "PropSpecDeep",
        "PropSpecDeepNC",
        "TheoremsDeep",
        "PinSpec",
        "Lift",
        "UniversalLift",
    ),
    "08": (
        "PinnedConversion",
        "PreparedDeep",
        "PropSpecDeep",
        "PropSpecDeepNC",
        "TheoremsDeep",
        "PinSpec",
        "Lift",
        "UniversalLift",
    ),
    "09": (
        "PinnedConversion",
        "PreparedDeep",
        "PreparedComposed",
        "PropSpecDeep",
        "PropSpecDeepNC",
        "TheoremsDeep",
        "PinSpecModel",
        "PinSpecNeg",
        "Lift",
        "LiftKernel",
        "LiftObs",
        "LiftEq",
        "Refinement",
        "UniversalLift",
        "DecisionDagCore",
        "ObsCongruenceProbe",
        "ObsCongruenceProbeBase",
    ),
    "10": (
        "PinnedConversion",
        "PreparedDeep",
        "PropSpecDeep",
        "PropSpecDeepNC",
        "TheoremsDeep",
        "PinSpec",
        "Lift",
        "UniversalLift",
    ),
}
DEEP_PIN_BANK = re.compile(r"[0-9]{2}\Z")

MAX_LOG_BYTES = 64 * 1024 * 1024
MAX_LOG_LINE_BYTES = 4 * 1024 * 1024
MAX_RECORD_LINE_BYTES = 64 * 1024
MAX_JSON_FILE_BYTES = 256 * 1024
MAX_MANIFEST_BYTES = 8 * 1024 * 1024
MAX_JSON_DEPTH = 12
# 8192 (Wave-H finding): the campaign ledger legitimately grows past 1024
# nodes as per-row attempts accumulate (24 rows x attempts x sealed paths);
# fail-closed semantics unchanged — the bound still rejects unbounded input.
MAX_JSON_NODES = 8192
MAX_JSON_STRING_BYTES = 4096
MAX_TREE_FILES = 100_000
MAX_TREE_BYTES = 256 * 1024 * 1024
MAX_TREE_FILE_BYTES = 64 * 1024 * 1024
MAX_PATH_BYTES = 4096

LEAN_SOURCE_FIELDS = (
    "root",
    "spec",
    "prepared",
    "obligations",
    "theorems",
    "diagnostics",
    "optimize",
)
DECLARED_PACKAGE_NAMES = {
    "Lean-blaster": "Blaster",
    "PlutusCoreBlaster": "PlutusCore",
    "CardanoLedgerApiBlaster": "CardanoLedgerApi",
}
TREE_EXCLUDED_DIRECTORIES = frozenset(
    {
        ".git",
        ".lake",
        ".cache",
        ".direnv",
        ".build",
        "_build",
        "build",
        "dist",
        "result",
        "__pycache__",
    }
)
TREE_EXCLUDED_SUFFIXES = (
    ".olean",
    ".ilean",
    ".o",
    ".a",
    ".so",
    ".dylib",
    ".dll",
    ".trace",
    ".pyc",
)
TREE_POLICY = {
    "schema": "cabol.blaster.dependency-tree/v1",
    "excludedDirectories": sorted(TREE_EXCLUDED_DIRECTORIES),
    "excludedSuffixes": list(TREE_EXCLUDED_SUFFIXES),
    "symlinks": "reject",
}


class ProvenanceError(ValueError):
    """A proof log or provenance record is not safe to accept."""


def sha256_file(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as handle:
        for chunk in iter(lambda: handle.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def sha256_bounded_file(path: Path, *, max_bytes: int, purpose: str) -> str:
    digest = hashlib.sha256()
    total = 0
    try:
        mode = path.lstat().st_mode
        if not stat.S_ISREG(mode) or path.is_symlink():
            raise ProvenanceError(f"{purpose} is not a regular file")
        with path.open("rb") as handle:
            for chunk in iter(lambda: handle.read(1024 * 1024), b""):
                total += len(chunk)
                if total > max_bytes:
                    raise ProvenanceError(f"{purpose} exceeds file size limit")
                digest.update(chunk)
    except OSError as exc:
        raise ProvenanceError(f"cannot read {purpose}: {exc}") from exc
    return digest.hexdigest()


def canonical_json(value: Any) -> str:
    return json.dumps(value, sort_keys=True, separators=(",", ":"), ensure_ascii=True)


def sha256_json(value: Any) -> str:
    return hashlib.sha256(canonical_json(value).encode("ascii")).hexdigest()


def _strict_object(pairs: list[tuple[str, Any]]) -> dict[str, Any]:
    result: dict[str, Any] = {}
    for key, value in pairs:
        if key in result:
            raise ProvenanceError(f"duplicate JSON key {key!r}")
        result[key] = value
    return result


def _check_json_bounds(
    value: Any,
    *,
    purpose: str,
    max_depth: int = MAX_JSON_DEPTH,
    max_nodes: int = MAX_JSON_NODES,
    max_string_bytes: int = MAX_JSON_STRING_BYTES,
) -> None:
    nodes = 0

    def visit(item: Any, depth: int) -> None:
        nonlocal nodes
        nodes += 1
        if nodes > max_nodes:
            raise ProvenanceError(f"{purpose} exceeds JSON node count limit")
        if depth > max_depth:
            raise ProvenanceError(f"{purpose} exceeds JSON depth limit")
        if item is None or isinstance(item, (bool, int, float)):
            return
        if isinstance(item, str):
            if len(item.encode("utf-8")) > max_string_bytes:
                raise ProvenanceError(f"{purpose} JSON string exceeds size limit")
            return
        if isinstance(item, list):
            if len(item) > 128:
                raise ProvenanceError(f"{purpose} JSON list exceeds count limit")
            for child in item:
                visit(child, depth + 1)
            return
        if isinstance(item, dict):
            if len(item) > 128:
                raise ProvenanceError(f"{purpose} JSON object exceeds field count limit")
            for key, child in item.items():
                if not isinstance(key, str):
                    raise ProvenanceError(f"{purpose} JSON key is not a string")
                visit(key, depth + 1)
                visit(child, depth + 1)
            return
        raise ProvenanceError(f"{purpose} has unsupported JSON type {type(item).__name__}")

    visit(value, 0)


def _decode_json(text: str, *, purpose: str, canonical: bool) -> Any:
    try:
        value = json.loads(text, object_pairs_hook=_strict_object)
    except ProvenanceError:
        raise
    except (json.JSONDecodeError, TypeError, ValueError) as exc:
        raise ProvenanceError(f"malformed {purpose}: {exc}") from exc
    _check_json_bounds(value, purpose=purpose)
    if canonical and text != canonical_json(value):
        raise ProvenanceError(f"{purpose} is not canonical single-line JSON")
    return value


def load_bounded_json_file(
    path: Path,
    *,
    purpose: str,
    max_bytes: int = MAX_JSON_FILE_BYTES,
    max_depth: int = MAX_JSON_DEPTH,
    max_nodes: int = MAX_JSON_NODES,
    max_string_bytes: int = MAX_JSON_STRING_BYTES,
) -> Any:
    try:
        metadata = path.lstat()
        if not stat.S_ISREG(metadata.st_mode) or path.is_symlink():
            raise ProvenanceError(f"{purpose} is not a regular file")
        size = metadata.st_size
        if size > max_bytes:
            raise ProvenanceError(f"{purpose} exceeds file size limit")
        with path.open("rb") as handle:
            data = handle.read(max_bytes + 1)
        if len(data) > max_bytes:
            raise ProvenanceError(f"{purpose} exceeds file size limit")
    except OSError as exc:
        raise ProvenanceError(f"cannot read {purpose}: {exc}") from exc
    try:
        text = data.decode("utf-8", errors="strict")
    except UnicodeDecodeError as exc:
        raise ProvenanceError(f"{purpose} is not strict UTF-8") from exc
    try:
        value = json.loads(text, object_pairs_hook=_strict_object)
    except ProvenanceError:
        raise
    except (json.JSONDecodeError, TypeError, ValueError) as exc:
        raise ProvenanceError(f"malformed {purpose}: {exc}") from exc
    _check_json_bounds(
        value,
        purpose=purpose,
        max_depth=max_depth,
        max_nodes=max_nodes,
        max_string_bytes=max_string_bytes,
    )
    return value


def _stored_path(path: Path, repo: Path) -> str:
    resolved = path.resolve(strict=True)
    value: str
    try:
        value = resolved.relative_to(repo.resolve(strict=True)).as_posix()
    except ValueError:
        value = str(resolved)
    if len(value.encode("utf-8")) > MAX_PATH_BYTES:
        raise ProvenanceError("stored provenance path exceeds size limit")
    return value


def _resolve_stored_path(value: Any, repo: Path, field: str) -> Path:
    if (
        not isinstance(value, str)
        or not value
        or len(value.encode("utf-8")) > MAX_PATH_BYTES
    ):
        raise ProvenanceError(f"malformed provenance stamp: {field} must be a bounded path")
    path = Path(value)
    if not path.is_absolute():
        if ".." in path.parts:
            raise ProvenanceError(f"malformed provenance stamp: {field} escapes the repository")
        path = repo / path
    return path


def _required_file(path: Path, field: str) -> Path:
    if not path.is_file() or path.is_symlink():
        raise ProvenanceError(f"missing generated provenance input: {field}: {path}")
    return path


def _project_file(project: Path, value: Any, field: str) -> Path:
    if not isinstance(value, str) or not value:
        raise ProvenanceError(f"manifest {field} must be a non-empty path")
    candidate = Path(value)
    if candidate.is_absolute():
        raise ProvenanceError(f"manifest {field} must be project-relative")
    resolved = (project / candidate).resolve()
    try:
        resolved.relative_to(project.resolve(strict=True))
    except ValueError as exc:
        raise ProvenanceError(f"manifest {field} escapes the generated project") from exc
    return _required_file(resolved, field)


def _manifest_source(project: Path, repo: Path, value: Any) -> Path:
    if not isinstance(value, str) or not value:
        raise ProvenanceError("manifest source.filename must be a non-empty path")
    candidate = Path(value)
    if candidate.is_absolute():
        return _required_file(candidate.resolve(), "source.filename")
    repo_candidate = (repo / candidate).resolve()
    if repo_candidate.is_file():
        return _required_file(repo_candidate, "source.filename")
    return _required_file((project / candidate).resolve(), "source.filename")


def _manifest_dependencies(value: Any) -> dict[str, dict[str, str]]:
    if not isinstance(value, dict) or not value or len(value) > 32:
        raise ProvenanceError("manifest blasterDependencies must be a bounded non-empty object")
    revisions: dict[str, dict[str, str]] = {}
    for name, record in sorted(value.items()):
        if not isinstance(name, str) or not name or not isinstance(record, dict):
            raise ProvenanceError("manifest blasterDependencies contains a malformed entry")
        if set(record) != {"url", "rev"}:
            raise ProvenanceError(
                f"manifest blasterDependencies.{name} must contain only url and rev"
            )
        url = record.get("url")
        revision = record.get("rev")
        if (
            not isinstance(url, str)
            or not url
            or len(url.encode("utf-8")) > 2048
            or not isinstance(revision, str)
            or HEX_REVISION.fullmatch(revision) is None
        ):
            raise ProvenanceError(
                f"manifest blasterDependencies.{name} requires a bounded url and 40-hex rev"
            )
        revisions[name] = {"url": url, "rev": revision}
    return revisions


def _normalized_git_url(value: str) -> str:
    return value[:-4] if value.endswith(".git") else value


def _lock_packages(lock: Any, declared: dict[str, dict[str, str]]) -> list[dict[str, str]]:
    if not isinstance(lock, dict):
        raise ProvenanceError("lake-manifest.json must be an object")
    packages_dir = lock.get("packagesDir")
    packages = lock.get("packages")
    if not isinstance(packages_dir, str) or not packages_dir or Path(packages_dir).is_absolute():
        raise ProvenanceError("lake-manifest packagesDir must be project-relative")
    if ".." in Path(packages_dir).parts:
        raise ProvenanceError("lake-manifest packagesDir escapes the project")
    if not isinstance(packages, list) or not packages or len(packages) > 128:
        raise ProvenanceError("lake-manifest packages must be a bounded non-empty list")
    if set(declared) != set(DECLARED_PACKAGE_NAMES):
        raise ProvenanceError("manifest dependency names do not match the pinned package set")
    locked_by_name: dict[str, dict[str, Any]] = {}
    names: set[str] = set()
    for raw in packages:
        if not isinstance(raw, dict):
            raise ProvenanceError("lake-manifest package entry must be an object")
        name = raw.get("name")
        if (
            not isinstance(name, str)
            or not name
            or "/" in name
            or name in {".", ".."}
        ):
            raise ProvenanceError("lake-manifest package name is malformed")
        if name in names:
            raise ProvenanceError(f"lake-manifest duplicate package name: {name}")
        names.add(name)
        locked_by_name[name] = raw

    expected_names = set(DECLARED_PACKAGE_NAMES.values())
    if names != expected_names:
        raise ProvenanceError("lake lock package set does not match manifest-declared pins")

    locked: list[dict[str, str]] = []
    for declared_name, expected in declared.items():
        package_name = DECLARED_PACKAGE_NAMES[declared_name]
        raw = locked_by_name[package_name]
        lock_type = raw.get("type")
        if lock_type == "git":
            url, revision = raw.get("url"), raw.get("rev")
            if not isinstance(url, str) or not url:
                raise ProvenanceError(f"lake git lock URL is malformed for {package_name}")
            if not isinstance(revision, str) or HEX_REVISION.fullmatch(revision) is None:
                raise ProvenanceError(f"lake git lock revision is malformed for {package_name}")
            if _normalized_git_url(url) != _normalized_git_url(expected["url"]):
                raise ProvenanceError(
                    f"lake lock URL mismatch for declared dependency {declared_name}"
                )
            if revision != expected["rev"]:
                raise ProvenanceError(
                    f"lake lock revision mismatch for declared dependency {declared_name}"
                )
            input_revision = raw.get("inputRev")
            if input_revision is not None and input_revision != revision:
                raise ProvenanceError(
                    f"lake lock input revision differs from resolved revision for {package_name}"
                )
            tree_relative = Path(packages_dir) / package_name
        elif lock_type == "path":
            directory = raw.get("dir")
            if (
                not isinstance(directory, str)
                or not directory
                or Path(directory).is_absolute()
                or ".." in Path(directory).parts
            ):
                raise ProvenanceError(f"lake path lock directory is unsafe for {package_name}")
            tree_relative = Path(directory)
        else:
            raise ProvenanceError(
                f"lake lock type is unsupported for {package_name}: {lock_type!r}"
            )
        locked.append(
            {
                "declaredName": declared_name,
                "name": package_name,
                "lockType": lock_type,
                "url": expected["url"],
                "rev": expected["rev"],
                "treeRelative": tree_relative.as_posix(),
            }
        )
    return sorted(locked, key=lambda item: item["name"])


def _tree_digest(root: Path) -> dict[str, int | str]:
    if not root.is_dir() or root.is_symlink():
        raise ProvenanceError(f"dependency tree is missing or unsafe: {root}")
    digest = hashlib.sha256(b"CABOL_BLASTER_DEPENDENCY_TREE_V1\0")
    file_count = 0
    byte_count = 0
    stack = [root]
    while stack:
        directory = stack.pop()
        try:
            entries = sorted(os.scandir(directory), key=lambda entry: entry.name)
        except OSError as exc:
            raise ProvenanceError(f"cannot scan dependency tree {directory}: {exc}") from exc
        child_directories: list[Path] = []
        for entry in entries:
            path = Path(entry.path)
            relative = path.relative_to(root).as_posix()
            encoded_path = relative.encode("utf-8")
            if not encoded_path or len(encoded_path) > MAX_PATH_BYTES:
                raise ProvenanceError("dependency tree path exceeds size limit")
            try:
                mode = entry.stat(follow_symlinks=False).st_mode
            except OSError as exc:
                raise ProvenanceError(f"cannot stat dependency tree entry {path}: {exc}") from exc
            if stat.S_ISDIR(mode):
                if entry.name not in TREE_EXCLUDED_DIRECTORIES:
                    child_directories.append(path)
                continue
            if any(entry.name.endswith(suffix) for suffix in TREE_EXCLUDED_SUFFIXES):
                continue
            file_count += 1
            if file_count > MAX_TREE_FILES:
                raise ProvenanceError("dependency tree exceeds file count limit")
            digest.update(len(encoded_path).to_bytes(4, "big"))
            digest.update(encoded_path)
            if stat.S_ISLNK(mode):
                raise ProvenanceError(
                    f"dependency tree symlink is not sealable: {relative}"
                )
            elif stat.S_ISREG(mode):
                size = entry.stat(follow_symlinks=False).st_size
                if size > MAX_TREE_FILE_BYTES:
                    raise ProvenanceError(f"dependency tree file exceeds size limit: {relative}")
                byte_count += size
                if byte_count > MAX_TREE_BYTES:
                    raise ProvenanceError("dependency tree exceeds byte limit")
                digest.update(b"F")
                digest.update(size.to_bytes(8, "big"))
                read_size = 0
                with path.open("rb") as handle:
                    for chunk in iter(lambda: handle.read(1024 * 1024), b""):
                        read_size += len(chunk)
                        if read_size > size or read_size > MAX_TREE_FILE_BYTES:
                            raise ProvenanceError(
                                f"dependency tree file changed while sealing: {relative}"
                            )
                        digest.update(chunk)
                if read_size != size:
                    raise ProvenanceError(
                        f"dependency tree file changed while sealing: {relative}"
                    )
            else:
                raise ProvenanceError(f"dependency tree contains special file: {relative}")
        stack.extend(reversed(child_directories))
    return {"sha256": digest.hexdigest(), "fileCount": file_count, "byteCount": byte_count}


def _file_record(path: Path, repo: Path) -> dict[str, str]:
    path = _required_file(path, str(path))
    return {"path": _stored_path(path, repo), "sha256": sha256_file(path)}


def _absolute_file_record(path: Path) -> dict[str, str]:
    path = _required_file(path.resolve(), str(path))
    return {"path": str(path), "sha256": sha256_file(path)}


def _git_output(runner_repo: Path, *args: str) -> subprocess.CompletedProcess:
    git = shutil.which("git")
    if git is None:
        raise FileNotFoundError("git is not available")
    return subprocess.run(
        [git, "-C", str(runner_repo), *args],
        text=True,
        capture_output=True,
        timeout=180,
        check=False,
    )


def _generator_revision(runner_repo: Path) -> dict[str, Any]:
    """interfaces-freeze v1.1 §1: HEAD + porcelain dirt over proof-relevant paths.

    ``dirty`` is true when ``git status --porcelain`` over ``Makefile scripts
    src test flake.nix flake.lock`` reports ANY entry, tracked or untracked.
    Without git metadata the revision is ``unknown`` and ``dirty`` is true.
    """
    try:
        head = _git_output(runner_repo, "rev-parse", "HEAD")
    except (OSError, subprocess.TimeoutExpired):
        return {"gitRevision": "unknown", "dirty": True}
    if head.returncode != 0:
        return {"gitRevision": "unknown", "dirty": True}
    revision = head.stdout.strip()
    if HEX_REVISION.fullmatch(revision) is None:
        return {"gitRevision": "unknown", "dirty": True}
    try:
        status = _git_output(
            runner_repo, "status", "--porcelain", "--", *GENERATOR_REVISION_PATHS
        )
    except (OSError, subprocess.TimeoutExpired):
        return {"gitRevision": "unknown", "dirty": True}
    dirty = status.returncode != 0 or bool(status.stdout.strip())
    return {"gitRevision": revision, "dirty": dirty}


def seal_tool_identity(
    *, repo: Path, generator: Path, runner_repo: Path | None = None
) -> dict[str, Any]:
    """Seal the runner, provenance, and generator identities (freeze v1.1 §1)."""
    repo = repo.resolve(strict=True)
    runner_repo = (
        runner_repo.resolve(strict=True) if runner_repo is not None else SCRIPT_DIR.parent
    )
    runner = SCRIPT_DIR / RUNNER_SCRIPT_NAME
    provenance = SCRIPT_DIR / PROVENANCE_SCRIPT_NAME
    generator = _required_file(generator.resolve(), "cabol generator")
    if not os.access(generator, os.X_OK):
        raise ProvenanceError(f"cabol generator is not executable: {generator}")
    return {
        "runner": _file_record(runner, repo),
        "provenance": _file_record(provenance, repo),
        "generator": _absolute_file_record(generator),
        "generatorRevision": _generator_revision(runner_repo),
    }


def validate_tool_identity(value: Any) -> dict[str, Any]:
    record = _expect_keys(
        value,
        {"runner", "provenance", "generator", "generatorRevision"},
        "toolIdentity",
    )
    for field, expected_name in (
        ("runner", RUNNER_SCRIPT_NAME),
        ("provenance", PROVENANCE_SCRIPT_NAME),
    ):
        item = _validate_file_record(record[field], f"toolIdentity.{field}")
        if not item["path"].endswith(expected_name):
            raise ProvenanceError(
                f"malformed provenance stamp: toolIdentity.{field} path must "
                f"name {expected_name}"
            )
    generator = _validate_file_record(record["generator"], "toolIdentity.generator")
    if not Path(generator["path"]).is_absolute():
        raise ProvenanceError(
            "malformed provenance stamp: toolIdentity.generator path must be absolute"
        )
    revision = _expect_keys(
        record["generatorRevision"],
        {"gitRevision", "dirty"},
        "toolIdentity.generatorRevision",
    )
    if revision["gitRevision"] != "unknown" and (
        not isinstance(revision["gitRevision"], str)
        or HEX_REVISION.fullmatch(revision["gitRevision"]) is None
    ):
        raise ProvenanceError(
            "malformed provenance stamp: toolIdentity.generatorRevision.gitRevision"
        )
    if type(revision["dirty"]) is not bool:
        raise ProvenanceError(
            "malformed provenance stamp: toolIdentity.generatorRevision.dirty"
        )
    return record


def tool_identity_digest(tool_identity: Any) -> str:
    return sha256_json(validate_tool_identity(tool_identity))


@functools.lru_cache(maxsize=8)
def _current_proof_tools_output(repo_text: str) -> Path:
    repo = Path(repo_text).resolve(strict=True)
    nix = Path("/nix/var/nix/profiles/default/bin/nix")
    if not nix.is_file():
        raise ProvenanceError(
            "pinned Nix proof tools require /nix/var/nix/profiles/default/bin/nix"
        )
    try:
        result = subprocess.run(
            [str(nix), "path-info", f"{repo}#blaster-proof-tools"],
            text=True,
            capture_output=True,
            timeout=180,
            check=False,
        )
    except (OSError, subprocess.TimeoutExpired) as exc:
        raise ProvenanceError(f"cannot resolve pinned Nix proof tools: {exc}") from exc
    paths = [line for line in result.stdout.splitlines() if line]
    if result.returncode != 0 or len(paths) != 1:
        detail = result.stderr.strip()
        raise ProvenanceError(
            f"cannot resolve pinned Nix proof tools from the current flake: {detail}"
        )
    output = Path(paths[0])
    if (
        not output.is_dir()
        or output.parent != Path("/nix/store")
        or not output.name.endswith("-cabol-blaster-proof-tools")
    ):
        raise ProvenanceError("current flake returned an unsafe proof-tools output")
    return output


def current_official_proof_tools(repo: Path) -> Path:
    return _current_proof_tools_output(str(repo.resolve(strict=True)))


def resolve_official_proof_tool(
    *, repo: Path, proof_tools_root: Path, lake_path: Path
) -> dict[str, Any]:
    """Resolve and bind the exact current-flake Nix proof tool identity."""
    repo = repo.resolve(strict=True)
    expected = current_official_proof_tools(repo)
    try:
        supplied_root = proof_tools_root.resolve(strict=True)
    except OSError as exc:
        raise ProvenanceError(
            f"proof tools are not the current pinned Nix flake output: {proof_tools_root}"
        ) from exc
    if supplied_root != expected:
        raise ProvenanceError(
            f"proof tools are not the current pinned Nix flake output: {supplied_root}"
        )
    expected_lake = supplied_root / "bin/lake"
    if lake_path.absolute() != expected_lake or not expected_lake.is_file():
        raise ProvenanceError(
            f"Lake is not the current pinned Nix proof tool: {lake_path}"
        )
    try:
        resolved_lake = expected_lake.resolve(strict=True)
    except OSError as exc:
        raise ProvenanceError("current pinned Nix Lake is missing") from exc
    if len(resolved_lake.parents) < 3 or resolved_lake.parents[2] != Path("/nix/store"):
        raise ProvenanceError("pinned Lake does not resolve to a Nix store package")
    identity: dict[str, Any] = {
        "authority": "nix-flake",
        "proofToolsPath": str(supplied_root),
        "lakePath": str(expected_lake),
        "lakeResolvedPath": str(resolved_lake),
        "lakeSha256": sha256_file(resolved_lake),
        "flakeNix": _absolute_file_record(repo / "flake.nix"),
        "flakeLock": _absolute_file_record(repo / "flake.lock"),
    }
    validate_proof_tool(identity)
    return identity


def validate_proof_tool(identity: Any) -> dict[str, Any]:
    record = _expect_keys(
        identity,
        {
            "authority",
            "proofToolsPath",
            "lakePath",
            "lakeResolvedPath",
            "lakeSha256",
            "flakeNix",
            "flakeLock",
        },
        "proofTool",
    )
    if record["authority"] != "nix-flake":
        raise ProvenanceError("malformed proof tool authority")
    for field in ("proofToolsPath", "lakePath", "lakeResolvedPath"):
        value = _validate_bounded_string(record[field], f"proofTool.{field}")
        if not Path(value).is_absolute():
            raise ProvenanceError(f"malformed proof tool path: {field}")
    root = Path(record["proofToolsPath"])
    if (
        root.parent != Path("/nix/store")
        or not root.name.endswith("-cabol-blaster-proof-tools")
        or Path(record["lakePath"]) != root / "bin/lake"
        or len(Path(record["lakeResolvedPath"]).parents) < 3
        or Path(record["lakeResolvedPath"]).parents[2] != Path("/nix/store")
    ):
        raise ProvenanceError("malformed pinned Nix proof tool paths")
    _validate_hash(record["lakeSha256"], "proofTool.lakeSha256")
    _validate_file_record(record["flakeNix"], "proofTool.flakeNix")
    _validate_file_record(record["flakeLock"], "proofTool.flakeLock")
    flake_nix = Path(record["flakeNix"]["path"])
    flake_lock = Path(record["flakeLock"]["path"])
    if (
        not flake_nix.is_absolute()
        or not flake_lock.is_absolute()
        or flake_nix.name != "flake.nix"
        or flake_lock != flake_nix.parent / "flake.lock"
    ):
        raise ProvenanceError("malformed proof tool flake authority paths")
    return record


def proof_tool_digest(identity: Any) -> str:
    return sha256_json(validate_proof_tool(identity))


def verify_live_proof_tool(identity: Any, *, repo: Path | None = None) -> dict[str, Any]:
    record = validate_proof_tool(identity)
    root = Path(record["proofToolsPath"])
    lake = Path(record["lakePath"])
    resolved = Path(record["lakeResolvedPath"])
    try:
        live_lake = lake.resolve(strict=True)
    except OSError as exc:
        raise ProvenanceError("sealed pinned Nix proof tool is missing") from exc
    if not root.is_dir() or live_lake != resolved:
        raise ProvenanceError("sealed pinned Nix proof tool is missing or changed")
    if not resolved.is_file() or resolved.is_symlink() or sha256_file(resolved) != record["lakeSha256"]:
        raise ProvenanceError("sealed pinned Lake binary is missing or changed")
    verification_root = repo.resolve(strict=True) if repo is not None else Path.cwd().resolve()
    _verify_file(record["flakeNix"], verification_root, "proofTool.flakeNix")
    _verify_file(record["flakeLock"], verification_root, "proofTool.flakeLock")
    current = current_official_proof_tools(Path(record["flakeNix"]["path"]).parent)
    if root != current:
        raise ProvenanceError("sealed proof tool is not the current pinned Nix flake output")
    return record


def is_evidence_target(target: str) -> bool:
    """interfaces-freeze v1.1 §3.1: the only evidence-bearing Lake targets."""
    return target.endswith(".Theorems") or target == UNIVERSAL_LIFT_TARGET


def evidence_target_role(target: str) -> str:
    if target.endswith(".Theorems"):
        return "product"
    if target == UNIVERSAL_LIFT_TARGET:
        return "universal-lift"
    raise ProvenanceError(f"target is not evidence-bearing: {target}")


def validated_evidence_targets(targets: Any) -> list[str]:
    """Completion targets must include exactly one evidence role.

    A product run may carry additional manifest-declared targets alongside
    the *.Theorems target (the ctf-strict default
    Prepared,Obligations,Theorems,Diagnostics keeps working); what is
    forbidden is mixing the product and UniversalLift evidence roles in one
    completion, and completing a run with no evidence target at all.
    Manifest-declaredness itself is enforced by the runner's extra-target
    refusal on evidence-bearing runs and re-checked by status.
    """
    if (
        not isinstance(targets, list)
        or not targets
        or len(targets) > 32
        or any(
            not isinstance(target, str)
            or not target
            or len(target.encode("utf-8")) > 256
            for target in targets
        )
    ):
        raise ProvenanceError("malformed proof completion targets")
    roles = {
        evidence_target_role(target) for target in targets if is_evidence_target(target)
    }
    if not roles:
        raise ProvenanceError(
            "completion requires an evidence target (*.Theorems or "
            f"{UNIVERSAL_LIFT_TARGET})"
        )
    if len(roles) != 1:
        raise ProvenanceError(
            "completion targets must not mix product and UniversalLift evidence roles"
        )
    return targets


def deep_pin_required_modules(bank: str) -> tuple[str, ...]:
    if (
        not isinstance(bank, str)
        or DEEP_PIN_BANK.fullmatch(bank) is None
        or bank not in DEEP_PIN_BANKS
    ):
        raise ProvenanceError(f"unknown deep-pin bank: {bank!r}")
    return DEEP_PIN_BANKS[bank]


def deep_pin_section_digest(section: dict[str, Any]) -> str:
    """Unified deepPin closureDigest formula (WO-C-INT2, freeze v1.1 §3.1).

    ``sha256_json`` over the ``{module: sha256}`` mapping of exactly the
    frozen per-bank required module set — no ``bank`` field, no extra
    modules. Identical to ``blaster_status.deep_pin_closure_digest`` so a
    writer-sealed stamp classifies live (WO-C4 finding: the previous
    ``{"bank", "moduleDigests"}`` wrapper here made honest UL evidence
    unclassifiable).
    """
    return sha256_json(section["moduleDigests"])


def build_deep_pin_section(*, project_dir: Path, repo: Path, bank: str) -> dict[str, Any]:
    """Seal the copied-in committed deep-pin modules (freeze v1.1 §3.1)."""
    modules = deep_pin_required_modules(bank)
    project = project_dir.resolve(strict=True)
    repo = repo.resolve(strict=True)
    committed_dir = repo / "test" / f"blaster_bank{bank}_deep_pin"
    module_digests: dict[str, str] = {}
    for name in modules:
        copied = _required_file(
            project / "CabolBlaster" / f"{name}.lean", f"deep-pin module {name}"
        )
        committed = _required_file(
            committed_dir / f"{name}.lean", f"committed deep-pin module {name}"
        )
        copied_sha = sha256_file(copied)
        if copied_sha != sha256_file(committed):
            raise ProvenanceError(
                f"deep-pin module copy diverges from the committed source: {name}"
            )
        module_digests[name] = copied_sha
    section: dict[str, Any] = {
        "bank": bank,
        "moduleDigests": module_digests,
        "closureDigest": "",
    }
    section["closureDigest"] = deep_pin_section_digest(section)
    return section


def validate_deep_pin_section(value: Any) -> dict[str, Any]:
    record = _expect_keys(value, {"bank", "moduleDigests", "closureDigest"}, "deepPin")
    bank = record["bank"]
    modules = deep_pin_required_modules(bank)
    module_digests = record["moduleDigests"]
    if not isinstance(module_digests, dict) or set(module_digests) != set(modules):
        raise ProvenanceError(
            "malformed provenance stamp: deepPin moduleDigests must cover exactly "
            f"the bank {bank} required module set"
        )
    for name, digest in module_digests.items():
        _validate_hash(digest, f"deepPin.moduleDigests.{name}")
    _validate_hash(record["closureDigest"], "deepPin.closureDigest")
    if record["closureDigest"] != deep_pin_section_digest(record):
        raise ProvenanceError("malformed provenance stamp: deepPin closure digest mismatch")
    return record


def _load_generated_manifest(project: Path) -> tuple[Path, dict[str, Any]]:
    manifest_path = _required_file(project / "manifest.json", "manifest")
    manifest = load_bounded_json_file(
        manifest_path,
        purpose="generated manifest",
        max_bytes=MAX_MANIFEST_BYTES,
        max_depth=32,
        max_nodes=200_000,
        max_string_bytes=2 * 1024 * 1024,
    )
    if not isinstance(manifest, dict):
        raise ProvenanceError("generated manifest must be an object")
    return manifest_path, manifest


def build_provenance(
    *,
    project_dir: Path,
    repo: Path,
    prep_cek_patch: Path | None,
    proof_tool_identity: Any,
    generator: Path,
    deep_pin_bank: str | None = None,
) -> dict[str, Any]:
    """Hash the complete generated proof input after dependency patching."""
    project = project_dir.resolve(strict=True)
    repo = repo.resolve(strict=True)
    proof_tool = verify_live_proof_tool(proof_tool_identity, repo=repo)
    manifest_path, manifest = _load_generated_manifest(project)
    source_record = manifest.get("source")
    artifacts_record = manifest.get("artifacts")
    lean_record = manifest.get("lean")
    if not isinstance(source_record, dict):
        raise ProvenanceError("manifest source must be an object")
    if not isinstance(artifacts_record, dict) or not artifacts_record:
        raise ProvenanceError("manifest artifacts must be a non-empty object")
    if not isinstance(lean_record, dict):
        raise ProvenanceError("manifest lean must be an object")

    source = _manifest_source(project, repo, source_record.get("filename"))
    artifacts = {
        name: _file_record(_project_file(project, value, f"artifacts.{name}"), repo)
        for name, value in sorted(artifacts_record.items())
        if isinstance(name, str)
    }
    if set(artifacts) != set(artifacts_record):
        raise ProvenanceError("manifest artifact names must be strings")
    lean_sources = {
        name: _file_record(_project_file(project, lean_record.get(name), f"lean.{name}"), repo)
        for name in LEAN_SOURCE_FIELDS
    }
    lakefile = _required_file(project / "lakefile.lean", "lakefile.lean")
    toolchain = _required_file(project / "lean-toolchain", "lean-toolchain")
    declared_toolchain = lean_record.get("toolchain")
    try:
        live_toolchain = toolchain.read_text(encoding="utf-8", errors="strict").strip()
    except UnicodeDecodeError as exc:
        raise ProvenanceError("lean-toolchain is not strict UTF-8") from exc
    if (
        not isinstance(declared_toolchain, str)
        or not declared_toolchain
        or live_toolchain != declared_toolchain
    ):
        raise ProvenanceError("manifest Lean toolchain does not match lean-toolchain")
    lock_path = _required_file(project / "lake-manifest.json", "lake-manifest.json")
    declared = _manifest_dependencies(manifest.get("blasterDependencies"))
    lock = load_bounded_json_file(
        lock_path,
        purpose="lake-manifest.json",
        max_bytes=MAX_MANIFEST_BYTES,
        max_depth=24,
        max_nodes=50_000,
    )
    locked = _lock_packages(lock, declared)
    trees: list[dict[str, Any]] = []
    package_paths: dict[str, Path] = {}
    for package in locked:
        tree_path = (project / package["treeRelative"]).resolve()
        try:
            tree_path.relative_to(project)
        except ValueError as exc:
            raise ProvenanceError("lake lock dependency tree escapes the project") from exc
        package_paths[package["name"]] = tree_path
        tree = _tree_digest(tree_path)
        trees.append(
            {
                **{key: value for key, value in package.items() if key != "treeRelative"},
                "path": _stored_path(tree_path, repo),
                **tree,
            }
        )

    prep_target = package_paths["PlutusCore"] / "PlutusCore/UPLC/PreProcess.lean"
    if prep_cek_patch is None:
        if prep_target.is_file() and "cabolOptimizePrepSpecialized" in prep_target.read_text(
            encoding="utf-8", errors="replace"
        ):
            raise ProvenanceError("PREP_CEK is present but the stamped state is absent")
        prep: dict[str, Any] = {"state": "absent"}
    else:
        patch = _required_file(prep_cek_patch.resolve(), "PREP_CEK patch")
        prep_target = _required_file(prep_target, "patched PREP_CEK dependency")
        if "cabolOptimizePrepSpecialized" not in prep_target.read_text(
            encoding="utf-8", errors="replace"
        ):
            raise ProvenanceError("PREP_CEK patch was requested but is absent from dependency")
        prep = {
            "state": "applied",
            "path": _stored_path(patch, repo),
            "sha256": sha256_file(patch),
            "targetPath": _stored_path(prep_target, repo),
            "targetSha256": sha256_file(prep_target),
        }

    provenance: dict[str, Any] = {
        "schema": STAMP_SCHEMA,
        "phase": "post-generation-post-patch",
        "source": _file_record(source, repo),
        "projectManifest": _file_record(manifest_path, repo),
        "artifacts": artifacts,
        "leanSources": lean_sources,
        "buildInputs": {
            "lakefile": _file_record(lakefile, repo),
            "leanToolchain": _file_record(toolchain, repo),
            "lakeManifest": _file_record(lock_path, repo),
        },
        "proofTool": proof_tool,
        "prepCekPatch": prep,
        "dependencies": {
            "declared": declared,
            "declaredDigest": sha256_json(declared),
            "treePolicy": TREE_POLICY,
            "trees": trees,
            "treeSetDigest": sha256_json({"policy": TREE_POLICY, "trees": trees}),
        },
        # interfaces-freeze v1.1 §1: both product and UniversalLift evidence
        # runs seal the toolIdentity block.
        "toolIdentity": seal_tool_identity(repo=repo, generator=generator),
    }
    if deep_pin_bank is not None:
        provenance["deepPin"] = build_deep_pin_section(
            project_dir=project, repo=repo, bank=deep_pin_bank
        )
    validate_provenance(provenance)
    return provenance


def _expect_keys(value: Any, keys: set[str], field: str) -> dict[str, Any]:
    if not isinstance(value, dict) or set(value) != keys:
        actual = sorted(value) if isinstance(value, dict) else type(value).__name__
        raise ProvenanceError(
            f"malformed provenance stamp: {field} keys {actual!r}, expected {sorted(keys)!r}"
        )
    return value


def _validate_hash(value: Any, field: str) -> None:
    if not isinstance(value, str) or HEX_SHA256.fullmatch(value) is None:
        raise ProvenanceError(f"malformed provenance stamp: {field} is not SHA-256")


def _validate_bounded_string(value: Any, field: str, limit: int = MAX_PATH_BYTES) -> str:
    if not isinstance(value, str) or not value or len(value.encode("utf-8")) > limit:
        raise ProvenanceError(f"malformed provenance stamp: {field} is not a bounded string")
    return value


def _validate_file_record(value: Any, field: str) -> dict[str, Any]:
    record = _expect_keys(value, {"path", "sha256"}, field)
    _validate_bounded_string(record["path"], f"{field}.path")
    _validate_hash(record["sha256"], f"{field}.sha256")
    return record


REQUIRED_STAMP_KEYS = frozenset(
    {
        "schema", "phase", "source", "projectManifest", "artifacts",
        "leanSources", "buildInputs", "proofTool", "prepCekPatch", "dependencies",
        "toolIdentity",
    }
)
OPTIONAL_STAMP_KEYS = frozenset({"deepPin"})


def validate_provenance(provenance: Any) -> dict[str, Any]:
    _check_json_bounds(provenance, purpose="provenance stamp")
    if not isinstance(provenance, dict):
        raise ProvenanceError(
            f"malformed provenance stamp: expected object, got {type(provenance).__name__}"
        )
    missing = REQUIRED_STAMP_KEYS - set(provenance)
    unexpected = set(provenance) - REQUIRED_STAMP_KEYS - OPTIONAL_STAMP_KEYS
    if missing or unexpected:
        raise ProvenanceError(
            f"malformed provenance stamp: keys missing={sorted(missing)!r}, "
            f"unexpected={sorted(unexpected)!r}, "
            f"expected base={sorted(REQUIRED_STAMP_KEYS)!r}"
        )
    record = provenance
    if record["schema"] != STAMP_SCHEMA or record["phase"] != "post-generation-post-patch":
        raise ProvenanceError("malformed provenance stamp: unsupported schema or phase")
    _validate_file_record(record["source"], "source")
    _validate_file_record(record["projectManifest"], "projectManifest")
    artifacts = record["artifacts"]
    if not isinstance(artifacts, dict) or not artifacts or len(artifacts) > 32:
        raise ProvenanceError("malformed provenance stamp: artifacts")
    for name, value in artifacts.items():
        _validate_bounded_string(name, "artifacts key", 128)
        _validate_file_record(value, f"artifacts.{name}")
    lean_sources = _expect_keys(record["leanSources"], set(LEAN_SOURCE_FIELDS), "leanSources")
    for name in LEAN_SOURCE_FIELDS:
        _validate_file_record(lean_sources[name], f"leanSources.{name}")
    build_inputs = _expect_keys(
        record["buildInputs"], {"lakefile", "leanToolchain", "lakeManifest"}, "buildInputs"
    )
    for name, value in build_inputs.items():
        _validate_file_record(value, f"buildInputs.{name}")
    validate_proof_tool(record["proofTool"])

    prep = record["prepCekPatch"]
    if prep != {"state": "absent"}:
        prep = _expect_keys(
            prep, {"state", "path", "sha256", "targetPath", "targetSha256"}, "prepCekPatch"
        )
        if prep["state"] != "applied":
            raise ProvenanceError("malformed provenance stamp: prepCekPatch state")
        _validate_bounded_string(prep["path"], "prepCekPatch.path")
        _validate_hash(prep["sha256"], "prepCekPatch.sha256")
        _validate_bounded_string(prep["targetPath"], "prepCekPatch.targetPath")
        _validate_hash(prep["targetSha256"], "prepCekPatch.targetSha256")

    dependencies = _expect_keys(
        record["dependencies"],
        {"declared", "declaredDigest", "treePolicy", "trees", "treeSetDigest"},
        "dependencies",
    )
    declared = _manifest_dependencies(dependencies["declared"])
    _validate_hash(dependencies["declaredDigest"], "dependencies.declaredDigest")
    if dependencies["declaredDigest"] != sha256_json(declared):
        raise ProvenanceError("malformed provenance stamp: declared dependency digest mismatch")
    if dependencies["treePolicy"] != TREE_POLICY:
        raise ProvenanceError("malformed provenance stamp: unsupported dependency tree policy")
    trees = dependencies["trees"]
    if not isinstance(trees, list) or not trees or len(trees) > 128:
        raise ProvenanceError("malformed provenance stamp: dependency trees")
    prior_name = ""
    sealed_names: set[str] = set()
    for index, tree in enumerate(trees):
        item = _expect_keys(
            tree,
            {
                "declaredName", "name", "lockType", "url", "rev", "path",
                "sha256", "fileCount", "byteCount",
            },
            f"dependencies.trees[{index}]",
        )
        name = _validate_bounded_string(item["name"], "dependency tree name", 256)
        if name <= prior_name:
            raise ProvenanceError("malformed provenance stamp: dependency trees not uniquely sorted")
        prior_name = name
        sealed_names.add(name)
        declared_name = _validate_bounded_string(
            item["declaredName"], "declared dependency name", 256
        )
        if DECLARED_PACKAGE_NAMES.get(declared_name) != name:
            raise ProvenanceError("malformed provenance stamp: dependency name binding")
        if item["lockType"] not in {"git", "path"}:
            raise ProvenanceError("malformed provenance stamp: dependency lock type")
        _validate_bounded_string(item["url"], "dependency tree url", 2048)
        if not isinstance(item["rev"], str) or HEX_REVISION.fullmatch(item["rev"]) is None:
            raise ProvenanceError("malformed provenance stamp: dependency tree revision")
        if declared.get(declared_name) != {"url": item["url"], "rev": item["rev"]}:
            raise ProvenanceError("malformed provenance stamp: dependency pin binding")
        _validate_bounded_string(item["path"], "dependency tree path")
        _validate_hash(item["sha256"], "dependency tree hash")
        for count_field, maximum in (("fileCount", MAX_TREE_FILES), ("byteCount", MAX_TREE_BYTES)):
            count = item[count_field]
            if type(count) is not int or count < 0 or count > maximum:
                raise ProvenanceError(f"malformed provenance stamp: dependency {count_field}")
    if sealed_names != set(DECLARED_PACKAGE_NAMES.values()):
        raise ProvenanceError("malformed provenance stamp: incomplete dependency trees")
    _validate_hash(dependencies["treeSetDigest"], "dependencies.treeSetDigest")
    if dependencies["treeSetDigest"] != sha256_json(
        {"policy": TREE_POLICY, "trees": trees}
    ):
        raise ProvenanceError("malformed provenance stamp: dependency tree set digest mismatch")
    validate_tool_identity(record["toolIdentity"])
    if "deepPin" in record:
        validate_deep_pin_section(record["deepPin"])
    return record


def provenance_digest(provenance: Any) -> str:
    return sha256_json(validate_provenance(provenance))


def _verify_file(record: dict[str, Any], repo: Path, field: str) -> None:
    path = _resolve_stored_path(record["path"], repo, f"{field}.path")
    if not path.is_file() or path.is_symlink():
        raise ProvenanceError(f"sealed provenance file is missing: {field}: {path}")
    if sha256_file(path) != record["sha256"]:
        if field == "source":
            raise ProvenanceError("sealed provenance source hash mismatch")
        if field.startswith("artifacts."):
            raise ProvenanceError(f"generated artifact hash mismatch: {field.removeprefix('artifacts.')}")
        raise ProvenanceError(f"sealed provenance hash mismatch: {field}")


def verify_live_provenance(provenance: Any, *, repo: Path) -> dict[str, Any]:
    """Require every sealed proof input to exist and match current bytes."""
    record = validate_provenance(provenance)
    repo = repo.resolve(strict=True)
    _verify_file(record["source"], repo, "source")
    _verify_file(record["projectManifest"], repo, "projectManifest")
    for name, value in record["artifacts"].items():
        _verify_file(value, repo, f"artifacts.{name}")
    for name, value in record["leanSources"].items():
        _verify_file(value, repo, f"leanSources.{name}")
    for name, value in record["buildInputs"].items():
        _verify_file(value, repo, f"buildInputs.{name}")
    verify_live_proof_tool(record["proofTool"], repo=repo)
    prep = record["prepCekPatch"]
    if prep["state"] == "applied":
        _verify_file({"path": prep["path"], "sha256": prep["sha256"]}, repo, "prepCekPatch")
        _verify_file(
            {"path": prep["targetPath"], "sha256": prep["targetSha256"]},
            repo,
            "prepCekPatch.target",
        )
    for tree in record["dependencies"]["trees"]:
        path = _resolve_stored_path(tree["path"], repo, "dependency tree path")
        actual = _tree_digest(path)
        expected = {key: tree[key] for key in ("sha256", "fileCount", "byteCount")}
        if actual != expected:
            raise ProvenanceError(f"sealed dependency tree mismatch: {tree['name']}")
    # interfaces-freeze v1.1 §1: runner/provenance paths are re-hashed live; a
    # mismatch makes the receipt stale. The generator is re-hashed only while
    # its recorded path still exists (freeze §1 closure-eligibility rule).
    identity = record["toolIdentity"]
    for field in ("runner", "provenance"):
        _verify_file(identity[field], repo, f"toolIdentity.{field}")
    generator_path = Path(identity["generator"]["path"])
    if generator_path.is_file() and not generator_path.is_symlink():
        if sha256_file(generator_path) != identity["generator"]["sha256"]:
            raise ProvenanceError(
                "sealed provenance hash mismatch: toolIdentity.generator"
            )
    if "deepPin" in record:
        section = record["deepPin"]
        project = _resolve_stored_path(
            record["projectManifest"]["path"], repo, "projectManifest.path"
        ).parent
        for name, digest in section["moduleDigests"].items():
            copied = project / "CabolBlaster" / f"{name}.lean"
            if (
                not copied.is_file()
                or copied.is_symlink()
                or sha256_file(copied) != digest
            ):
                raise ProvenanceError(f"sealed deep-pin module mismatch: {name}")
    return record


def _evidence_role(targets: list[str]) -> str:
    return evidence_target_role(
        next(target for target in targets if is_evidence_target(target))
    )


def _theorem_object_path(
    project: Path, provenance: dict[str, Any], repo: Path, targets: list[str]
) -> Path:
    if _evidence_role(targets) == "universal-lift":
        return (
            project
            / ".lake/build/lib/lean/CabolBlaster/UniversalLift.olean"
        )
    theorem_source = _resolve_stored_path(
        provenance["leanSources"]["theorems"]["path"], repo, "leanSources.theorems.path"
    )
    try:
        relative = theorem_source.resolve(strict=True).relative_to(project.resolve(strict=True))
    except ValueError as exc:
        raise ProvenanceError("theorem source is outside generated project") from exc
    if relative.suffix != ".lean":
        raise ProvenanceError("theorem source does not have .lean suffix")
    return project / ".lake/build/lib/lean" / relative.with_suffix(".olean")


def build_completion(
    *,
    project_dir: Path,
    repo: Path,
    prep_cek_patch: Path | None,
    proof_tool_identity: Any,
    generator: Path,
    provenance_digest_value: str,
    targets: list[str],
    deep_pin_bank: str | None = None,
) -> dict[str, Any]:
    project = project_dir.resolve(strict=True)
    repo = repo.resolve(strict=True)
    if HEX_SHA256.fullmatch(provenance_digest_value) is None:
        raise ProvenanceError("completion provenance digest is malformed")
    targets = validated_evidence_targets(targets)
    provenance = build_provenance(
        project_dir=project,
        repo=repo,
        prep_cek_patch=prep_cek_patch,
        proof_tool_identity=proof_tool_identity,
        generator=generator,
        deep_pin_bank=deep_pin_bank,
    )
    if provenance_digest(provenance) != provenance_digest_value:
        raise ProvenanceError("proof inputs changed after provenance stamp")
    theorem_object = _required_file(
        _theorem_object_path(project, provenance, repo, targets),
        "fresh UniversalLift object"
        if _evidence_role(targets) == "universal-lift"
        else "fresh Theorems object",
    )
    completion: dict[str, Any] = {
        "schema": COMPLETION_SCHEMA,
        "phase": "terminal-proof",
        "outcome": "Valid",
        "runnerExit": 0,
        "evidenceEligible": True,
        "toolMode": "nix-flake",
        "proofToolDigest": proof_tool_digest(provenance["proofTool"]),
        "provenanceDigest": provenance_digest_value,
        "targets": targets,
        "theoremObject": _file_record(theorem_object, repo),
        "toolIdentityDigest": tool_identity_digest(provenance["toolIdentity"]),
    }
    validate_completion(completion)
    return completion


def validate_completion(completion: Any) -> dict[str, Any]:
    _check_json_bounds(completion, purpose="proof completion")
    record = _expect_keys(
        completion,
        {
            "schema", "phase", "outcome", "runnerExit", "evidenceEligible",
            "toolMode", "proofToolDigest", "provenanceDigest", "targets", "theoremObject",
            "toolIdentityDigest",
        },
        "completion",
    )
    if (
        record["schema"] != COMPLETION_SCHEMA
        or record["phase"] != "terminal-proof"
        or record["outcome"] != "Valid"
        or type(record["runnerExit"]) is not int
        or record["runnerExit"] != 0
        or type(record["evidenceEligible"]) is not bool
        or record["toolMode"] != "nix-flake"
    ):
        raise ProvenanceError("malformed proof completion outcome")
    if record["evidenceEligible"] is not True:
        raise ProvenanceError("malformed proof completion eligibility")
    _validate_hash(record["proofToolDigest"], "completion.proofToolDigest")
    _validate_hash(record["provenanceDigest"], "completion.provenanceDigest")
    validated_evidence_targets(record["targets"])
    _validate_file_record(record["theoremObject"], "completion.theoremObject")
    _validate_hash(record["toolIdentityDigest"], "completion.toolIdentityDigest")
    return record


def completion_digest(completion: Any) -> str:
    return sha256_json(validate_completion(completion))


def verify_live_completion(
    completion: Any, *, provenance: Any, repo: Path
) -> dict[str, Any]:
    record = validate_completion(completion)
    provenance = validate_provenance(provenance)
    if record["proofToolDigest"] != proof_tool_digest(provenance["proofTool"]):
        raise ProvenanceError("completion proof tool identity mismatch")
    if record["provenanceDigest"] != provenance_digest(provenance):
        raise ProvenanceError("completion provenance digest mismatch")
    if record["toolIdentityDigest"] != tool_identity_digest(provenance["toolIdentity"]):
        raise ProvenanceError("completion tool identity mismatch")
    _verify_file(record["theoremObject"], repo.resolve(strict=True), "completion.theoremObject")
    return record


def format_stamp(provenance: Any) -> str:
    line = STAMP_PREFIX + canonical_json(validate_provenance(provenance))
    if len(line.encode("ascii")) > MAX_RECORD_LINE_BYTES:
        raise ProvenanceError("provenance stamp exceeds line size limit")
    return line


def format_completion(completion: Any) -> str:
    line = COMPLETION_PREFIX + canonical_json(validate_completion(completion))
    if len(line.encode("ascii")) > MAX_RECORD_LINE_BYTES:
        raise ProvenanceError("proof completion exceeds line size limit")
    return line


def _scan_log_records(log_path: Path) -> tuple[list[str], list[str]]:
    try:
        metadata = log_path.lstat()
        if not stat.S_ISREG(metadata.st_mode) or log_path.is_symlink():
            raise ProvenanceError("proof log is not a regular file")
        size = metadata.st_size
    except OSError as exc:
        raise ProvenanceError(f"cannot read proof log: {exc}") from exc
    if size > MAX_LOG_BYTES:
        raise ProvenanceError("proof log exceeds size limit")
    stamps: list[str] = []
    completions: list[str] = []
    total = 0
    try:
        with log_path.open("rb") as handle:
            while True:
                raw = handle.readline(MAX_LOG_LINE_BYTES + 1)
                if not raw:
                    break
                total += len(raw)
                if total > MAX_LOG_BYTES:
                    raise ProvenanceError("proof log exceeds size limit")
                if len(raw) > MAX_LOG_LINE_BYTES:
                    raise ProvenanceError("proof log line exceeds size limit")
                try:
                    line = raw.rstrip(b"\r\n").decode("utf-8", errors="strict")
                except UnicodeDecodeError as exc:
                    raise ProvenanceError("proof log is not strict UTF-8") from exc
                for prefix, records in (
                    (STAMP_PREFIX, stamps), (COMPLETION_PREFIX, completions)
                ):
                    if line.startswith(prefix):
                        # DEF-G-11: bound the same quantity the writer bounds
                        # (format_stamp/format_completion size PREFIX+content
                        # WITHOUT the newline) — the raw line includes the
                        # trailing newline, so a record written at exactly
                        # MAX_RECORD_LINE_BYTES was rejected on read-back.
                        if len(line.encode("utf-8")) > MAX_RECORD_LINE_BYTES:
                            raise ProvenanceError("proof record line exceeds size limit")
                        records.append(line[len(prefix):])
    except OSError as exc:
        raise ProvenanceError(f"cannot read proof log: {exc}") from exc
    return stamps, completions


def parse_proof_log(
    log_path: Path, *, require_completion: bool
) -> tuple[dict[str, Any], dict[str, Any] | None]:
    stamps, completions = _scan_log_records(log_path)
    if not stamps:
        raise ProvenanceError("missing Blaster provenance stamp in proof log")
    if len(stamps) != 1:
        raise ProvenanceError("duplicate Blaster provenance stamps in proof log")
    provenance = validate_provenance(
        _decode_json(stamps[0], purpose="Blaster provenance stamp", canonical=True)
    )
    if len(completions) > 1:
        raise ProvenanceError("duplicate Blaster proof completions in proof log")
    if not completions:
        if require_completion:
            raise ProvenanceError("missing Blaster proof completion in proof log")
        return provenance, None
    completion = validate_completion(
        _decode_json(completions[0], purpose="Blaster proof completion", canonical=True)
    )
    return provenance, completion


def parse_log_stamp(log_path: Path) -> dict[str, Any]:
    return parse_proof_log(log_path, require_completion=False)[0]


def parse_log_completion(log_path: Path) -> dict[str, Any]:
    completion = parse_proof_log(log_path, require_completion=True)[1]
    assert completion is not None
    return completion


def derive_failed_log_outcome(log_path: Path, *, runner_exit: int) -> str:
    """Classify a retained failed run without accepting caller-supplied status."""
    if type(runner_exit) is not int or runner_exit < 0 or runner_exit > 255:
        raise ProvenanceError("runner exit must be an integer from 0 through 255")
    timeout_seen = runner_exit == 124
    falsified_seen = False
    total = 0
    try:
        metadata = log_path.lstat()
        if not stat.S_ISREG(metadata.st_mode) or log_path.is_symlink():
            raise ProvenanceError("proof log is not a regular file")
        if metadata.st_size > MAX_LOG_BYTES:
            raise ProvenanceError("proof log exceeds size limit")
        with log_path.open("rb") as handle:
            while True:
                raw = handle.readline(MAX_LOG_LINE_BYTES + 1)
                if not raw:
                    break
                total += len(raw)
                if total > MAX_LOG_BYTES or len(raw) > MAX_LOG_LINE_BYTES:
                    raise ProvenanceError("proof log line or file exceeds size limit")
                try:
                    line = raw.decode("utf-8", errors="strict")
                except UnicodeDecodeError as exc:
                    raise ProvenanceError("proof log is not strict UTF-8") from exc
                if any(
                    marker in line
                    for marker in (
                        "Blaster Lake build timed out after",
                        "Blaster Lake build CabolBlaster.Theorems timed out after",
                    )
                ):
                    timeout_seen = True
                if any(
                    marker in line
                    for marker in (
                        "❌ Falsified",
                        "Goal was falsified",
                        "Tactic `blaster` failed: Goal was falsified",
                    )
                ):
                    falsified_seen = True
    except OSError as exc:
        raise ProvenanceError(f"cannot read proof log: {exc}") from exc
    if timeout_seen:
        return "timeout"
    if falsified_seen:
        return "Falsified"
    return "error"


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    subparsers = parser.add_subparsers(dest="command", required=True)
    emit = subparsers.add_parser("emit", help="Emit one post-patch provenance stamp")
    emit.add_argument("--project-dir", required=True, type=Path)
    emit.add_argument("--repo", required=True, type=Path)
    emit.add_argument("--prep-cek-patch", type=Path)
    emit.add_argument("--digest-file", type=Path)
    emit.add_argument("--proof-tool-identity", required=True, type=Path)
    emit.add_argument(
        "--generator",
        required=True,
        type=Path,
        help="The exact cabol executable that produced the generated tree",
    )
    emit.add_argument(
        "--deep-pin-bank",
        help="Two-digit residual bank for UniversalLift evidence runs",
    )
    complete = subparsers.add_parser("complete", help="Emit terminal proof completion")
    complete.add_argument("--project-dir", required=True, type=Path)
    complete.add_argument("--repo", required=True, type=Path)
    complete.add_argument("--prep-cek-patch", type=Path)
    complete.add_argument("--provenance-digest", required=True)
    complete.add_argument("--proof-tool-identity", required=True, type=Path)
    complete.add_argument(
        "--generator",
        required=True,
        type=Path,
        help="The exact cabol executable that produced the generated tree",
    )
    complete.add_argument(
        "--deep-pin-bank",
        help="Two-digit residual bank for UniversalLift evidence runs",
    )
    complete.add_argument("--target", action="append", required=True)
    resolve_tool = subparsers.add_parser(
        "resolve-tool", help="Resolve current-flake pinned proof tool identity"
    )
    resolve_tool.add_argument("--repo", required=True, type=Path)
    resolve_tool.add_argument("--proof-tools-root", required=True, type=Path)
    resolve_tool.add_argument("--lake", required=True, type=Path)
    resolve_tool.add_argument("--output", required=True, type=Path)
    verify = subparsers.add_parser("verify-log", help="Parse and live-check one proof log")
    verify.add_argument("--log", required=True, type=Path)
    verify.add_argument("--repo", required=True, type=Path)
    args = parser.parse_args()
    try:
        if args.command == "resolve-tool":
            identity = resolve_official_proof_tool(
                repo=args.repo,
                proof_tools_root=args.proof_tools_root,
                lake_path=args.lake,
            )
            args.output.write_text(canonical_json(identity) + "\n", encoding="ascii")
            print(proof_tool_digest(identity))
            return 0
        proof_tool = None
        if args.command in {"emit", "complete"}:
            proof_tool = load_bounded_json_file(
                args.proof_tool_identity, purpose="proof tool identity"
            )
            verify_live_proof_tool(proof_tool, repo=args.repo)
        if args.command == "emit":
            provenance = build_provenance(
                project_dir=args.project_dir,
                repo=args.repo,
                prep_cek_patch=args.prep_cek_patch,
                proof_tool_identity=proof_tool,
                generator=args.generator,
                deep_pin_bank=args.deep_pin_bank,
            )
            if args.digest_file is not None:
                args.digest_file.write_text(provenance_digest(provenance) + "\n", encoding="ascii")
            print(format_stamp(provenance))
        elif args.command == "complete":
            print(
                format_completion(
                    build_completion(
                        project_dir=args.project_dir,
                        repo=args.repo,
                        prep_cek_patch=args.prep_cek_patch,
                        proof_tool_identity=proof_tool,
                        generator=args.generator,
                        provenance_digest_value=args.provenance_digest,
                        targets=args.target,
                        deep_pin_bank=args.deep_pin_bank,
                    )
                )
            )
        else:
            provenance, completion = parse_proof_log(args.log, require_completion=True)
            verify_live_provenance(provenance, repo=args.repo)
            assert completion is not None
            verify_live_completion(completion, provenance=provenance, repo=args.repo)
            print(completion_digest(completion))
    except ProvenanceError as exc:
        print(f"FAIL: {exc}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
