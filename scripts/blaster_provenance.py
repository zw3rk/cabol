#!/usr/bin/env python3
"""Build, parse, and verify post-generation Blaster provenance stamps."""
from __future__ import annotations

import argparse
import hashlib
import json
import re
import sys
from pathlib import Path
from typing import Any

STAMP_PREFIX = "CABOL_BLASTER_PROVENANCE_V1 "
STAMP_SCHEMA = "cabol.blaster.provenance/v1"
HEX_SHA256 = re.compile(r"[0-9a-f]{64}\Z")


class ProvenanceError(ValueError):
    """A proof log or provenance record is not safe to accept."""


def sha256_file(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as handle:
        for chunk in iter(lambda: handle.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def canonical_json(value: Any) -> str:
    return json.dumps(value, sort_keys=True, separators=(",", ":"), ensure_ascii=True)


def sha256_json(value: Any) -> str:
    return hashlib.sha256(canonical_json(value).encode("utf-8")).hexdigest()


def _strict_object(pairs: list[tuple[str, Any]]) -> dict[str, Any]:
    result: dict[str, Any] = {}
    for key, value in pairs:
        if key in result:
            raise ProvenanceError(f"malformed provenance stamp: duplicate JSON key {key!r}")
        result[key] = value
    return result


def _stored_path(path: Path, repo: Path) -> str:
    resolved = path.resolve(strict=True)
    try:
        return resolved.relative_to(repo.resolve(strict=True)).as_posix()
    except ValueError:
        return str(resolved)


def _resolve_stored_path(value: Any, repo: Path, field: str) -> Path:
    if not isinstance(value, str) or not value:
        raise ProvenanceError(f"malformed provenance stamp: {field} must be a path")
    path = Path(value)
    if not path.is_absolute():
        if ".." in path.parts:
            raise ProvenanceError(
                f"malformed provenance stamp: {field} escapes the repository"
            )
        path = repo / path
    return path


def _required_file(path: Path, field: str) -> Path:
    if not path.is_file():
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
        return repo_candidate
    return _required_file((project / candidate).resolve(), "source.filename")


def _manifest_dependencies(value: Any) -> dict[str, dict[str, str]]:
    if not isinstance(value, dict) or not value:
        raise ProvenanceError("manifest blasterDependencies must be a non-empty object")
    revisions: dict[str, dict[str, str]] = {}
    for name, record in value.items():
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
            or not isinstance(revision, str)
            or re.fullmatch(r"[0-9a-f]{40}", revision) is None
        ):
            raise ProvenanceError(
                f"manifest blasterDependencies.{name} requires url and a 40-hex rev"
            )
        revisions[name] = {"url": url, "rev": revision}
    return revisions


def build_provenance(
    *, project_dir: Path, repo: Path, prep_cek_patch: Path | None
) -> dict[str, Any]:
    """Hash one complete generated project after dependency resolution."""
    project = project_dir.resolve(strict=True)
    repo = repo.resolve(strict=True)
    manifest_path = _required_file(project / "manifest.json", "manifest")
    try:
        manifest = json.loads(manifest_path.read_text(encoding="utf-8"))
    except (OSError, json.JSONDecodeError) as exc:
        raise ProvenanceError(f"cannot read generated manifest: {exc}") from exc
    if not isinstance(manifest, dict):
        raise ProvenanceError("generated manifest must be an object")

    source_record = manifest.get("source")
    artifacts_record = manifest.get("artifacts")
    lean_record = manifest.get("lean")
    if not isinstance(source_record, dict):
        raise ProvenanceError("manifest source must be an object")
    if not isinstance(artifacts_record, dict):
        raise ProvenanceError("manifest artifacts must be an object")
    if not isinstance(lean_record, dict):
        raise ProvenanceError("manifest lean must be an object")

    source = _manifest_source(project, repo, source_record.get("filename"))
    uplc = _project_file(project, artifacts_record.get("uplc"), "artifacts.uplc")
    single_cbor = _project_file(
        project, artifacts_record.get("singleCborHex"), "artifacts.singleCborHex"
    )
    theorems = _project_file(project, lean_record.get("theorems"), "lean.theorems")
    lock = _required_file(project / "lake-manifest.json", "lake-manifest.json")
    revisions = _manifest_dependencies(manifest.get("blasterDependencies"))
    prep_target = (
        project
        / ".lake/packages/PlutusCore/PlutusCore/UPLC/PreProcess.lean"
    )

    if prep_cek_patch is None:
        if prep_target.is_file() and "cabolOptimizePrepSpecialized" in prep_target.read_text(
            encoding="utf-8", errors="replace"
        ):
            raise ProvenanceError(
                "PREP_CEK is present in the dependency but the stamped state is absent"
            )
        prep: dict[str, Any] = {"state": "absent"}
    else:
        patch = _required_file(prep_cek_patch.resolve(), "PREP_CEK patch")
        prep_target = _required_file(prep_target, "patched PREP_CEK dependency")
        if "cabolOptimizePrepSpecialized" not in prep_target.read_text(
            encoding="utf-8", errors="replace"
        ):
            raise ProvenanceError(
                "PREP_CEK patch was requested but is absent from the dependency"
            )
        prep = {
            "state": "applied",
            "path": _stored_path(patch, repo),
            "sha256": sha256_file(patch),
            "targetPath": _stored_path(prep_target, repo),
            "targetSha256": sha256_file(prep_target),
        }

    provenance: dict[str, Any] = {
        "schema": STAMP_SCHEMA,
        "phase": "post-generation",
        "source": {"path": _stored_path(source, repo), "sha256": sha256_file(source)},
        "projectManifest": {
            "path": _stored_path(manifest_path, repo),
            "sha256": sha256_file(manifest_path),
        },
        "artifacts": {
            "uplc": {"path": _stored_path(uplc, repo), "sha256": sha256_file(uplc)},
            "singleCborHex": {
                "path": _stored_path(single_cbor, repo),
                "sha256": sha256_file(single_cbor),
            },
        },
        "theorems": {
            "path": _stored_path(theorems, repo),
            "sha256": sha256_file(theorems),
        },
        "prepCekPatch": prep,
        "dependencies": {
            "revisions": revisions,
            "revisionDigest": sha256_json(revisions),
            "lockPath": _stored_path(lock, repo),
            "lockSha256": sha256_file(lock),
        },
    }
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


def _validate_file_record(value: Any, field: str) -> dict[str, Any]:
    record = _expect_keys(value, {"path", "sha256"}, field)
    if not isinstance(record["path"], str) or not record["path"]:
        raise ProvenanceError(f"malformed provenance stamp: {field}.path")
    _validate_hash(record["sha256"], f"{field}.sha256")
    return record


def validate_provenance(provenance: Any) -> dict[str, Any]:
    record = _expect_keys(
        provenance,
        {
            "schema",
            "phase",
            "source",
            "projectManifest",
            "artifacts",
            "theorems",
            "prepCekPatch",
            "dependencies",
        },
        "provenance",
    )
    if record["schema"] != STAMP_SCHEMA or record["phase"] != "post-generation":
        raise ProvenanceError("malformed provenance stamp: unsupported schema or phase")
    _validate_file_record(record["source"], "source")
    _validate_file_record(record["projectManifest"], "projectManifest")
    artifacts = _expect_keys(record["artifacts"], {"uplc", "singleCborHex"}, "artifacts")
    _validate_file_record(artifacts["uplc"], "artifacts.uplc")
    _validate_file_record(artifacts["singleCborHex"], "artifacts.singleCborHex")
    _validate_file_record(record["theorems"], "theorems")

    prep = record["prepCekPatch"]
    if prep == {"state": "absent"}:
        pass
    else:
        prep = _expect_keys(
            prep,
            {"state", "path", "sha256", "targetPath", "targetSha256"},
            "prepCekPatch",
        )
        if prep["state"] != "applied" or not isinstance(prep["path"], str) or not prep["path"]:
            raise ProvenanceError("malformed provenance stamp: prepCekPatch state/path")
        _validate_hash(prep["sha256"], "prepCekPatch.sha256")
        if not isinstance(prep["targetPath"], str) or not prep["targetPath"]:
            raise ProvenanceError("malformed provenance stamp: prepCekPatch.targetPath")
        _validate_hash(prep["targetSha256"], "prepCekPatch.targetSha256")

    dependencies = _expect_keys(
        record["dependencies"],
        {"revisions", "revisionDigest", "lockPath", "lockSha256"},
        "dependencies",
    )
    revisions = _manifest_dependencies(dependencies["revisions"])
    _validate_hash(dependencies["revisionDigest"], "dependencies.revisionDigest")
    if dependencies["revisionDigest"] != sha256_json(revisions):
        raise ProvenanceError("malformed provenance stamp: dependency revision digest mismatch")
    if not isinstance(dependencies["lockPath"], str) or not dependencies["lockPath"]:
        raise ProvenanceError("malformed provenance stamp: dependencies.lockPath")
    _validate_hash(dependencies["lockSha256"], "dependencies.lockSha256")
    return record


def _verify_file(
    record: dict[str, Any], repo: Path, field: str, *, required: bool
) -> None:
    path = _resolve_stored_path(record["path"], repo, f"{field}.path")
    if not path.is_file():
        if required:
            raise ProvenanceError(f"sealed provenance file is missing: {field}: {path}")
        return
    if sha256_file(path) != record["sha256"]:
        if field == "source":
            raise ProvenanceError("sealed provenance source hash mismatch")
        if field.startswith("artifacts."):
            raise ProvenanceError(f"generated artifact hash mismatch: {field.removeprefix('artifacts.')}")
        raise ProvenanceError(f"sealed provenance hash mismatch: {field}")


def verify_live_provenance(
    provenance: Any, *, repo: Path, require_generated: bool
) -> dict[str, Any]:
    """Verify the source always and generated files when required or retained."""
    record = validate_provenance(provenance)
    repo = repo.resolve(strict=True)
    _verify_file(record["source"], repo, "source", required=True)
    _verify_file(
        record["projectManifest"], repo, "projectManifest", required=require_generated
    )
    _verify_file(
        record["artifacts"]["uplc"], repo, "artifacts.uplc", required=require_generated
    )
    _verify_file(
        record["artifacts"]["singleCborHex"],
        repo,
        "artifacts.singleCborHex",
        required=require_generated,
    )
    _verify_file(record["theorems"], repo, "theorems", required=require_generated)

    prep = record["prepCekPatch"]
    if prep["state"] == "applied":
        _verify_file(prep, repo, "prepCekPatch", required=True)
        _verify_file(
            {"path": prep["targetPath"], "sha256": prep["targetSha256"]},
            repo,
            "prepCekPatch.target",
            required=require_generated,
        )

    dependencies = record["dependencies"]
    lock_record = {
        "path": dependencies["lockPath"],
        "sha256": dependencies["lockSha256"],
    }
    _verify_file(lock_record, repo, "dependencies.lock", required=require_generated)
    if require_generated:
        manifest_path = _resolve_stored_path(
            record["projectManifest"]["path"], repo, "projectManifest.path"
        )
        patch_path = None
        if prep["state"] == "applied":
            patch_path = _resolve_stored_path(
                prep["path"], repo, "prepCekPatch.path"
            )
        rebuilt = build_provenance(
            project_dir=manifest_path.parent,
            repo=repo,
            prep_cek_patch=patch_path,
        )
        if rebuilt != record:
            raise ProvenanceError(
                "sealed provenance does not match the generated project manifest"
            )
    return record


def format_stamp(provenance: Any) -> str:
    return STAMP_PREFIX + canonical_json(validate_provenance(provenance))


def parse_log_stamp(log_path: Path) -> dict[str, Any]:
    try:
        lines = log_path.read_text(encoding="utf-8", errors="replace").splitlines()
    except OSError as exc:
        raise ProvenanceError(f"cannot read proof log: {exc}") from exc
    stamped = [line[len(STAMP_PREFIX) :] for line in lines if line.startswith(STAMP_PREFIX)]
    if not stamped:
        raise ProvenanceError("missing Blaster provenance stamp in proof log")
    if len(stamped) != 1:
        raise ProvenanceError("duplicate Blaster provenance stamps in proof log")
    try:
        parsed = json.loads(stamped[0], object_pairs_hook=_strict_object)
    except ProvenanceError:
        raise
    except (json.JSONDecodeError, TypeError) as exc:
        raise ProvenanceError(f"malformed Blaster provenance stamp: {exc}") from exc
    return validate_provenance(parsed)


def provenance_digest(provenance: Any) -> str:
    return sha256_json(validate_provenance(provenance))


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    subparsers = parser.add_subparsers(dest="command", required=True)
    emit = subparsers.add_parser("emit", help="Emit one post-generation stamp")
    emit.add_argument("--project-dir", required=True, type=Path)
    emit.add_argument("--repo", required=True, type=Path)
    emit.add_argument("--prep-cek-patch", type=Path)
    verify = subparsers.add_parser("verify-log", help="Parse and live-check one log stamp")
    verify.add_argument("--log", required=True, type=Path)
    verify.add_argument("--repo", required=True, type=Path)
    verify.add_argument("--require-generated", action="store_true")
    args = parser.parse_args()
    try:
        if args.command == "emit":
            print(
                format_stamp(
                    build_provenance(
                        project_dir=args.project_dir,
                        repo=args.repo,
                        prep_cek_patch=args.prep_cek_patch,
                    )
                )
            )
        else:
            provenance = parse_log_stamp(args.log)
            verify_live_provenance(
                provenance, repo=args.repo, require_generated=args.require_generated
            )
            print(provenance_digest(provenance))
    except ProvenanceError as exc:
        print(f"FAIL: {exc}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
