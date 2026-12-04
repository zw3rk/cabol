#!/usr/bin/env python3
"""Run actual private observations, frozen documents and one full40 A/B export.

This writes an exclusive UNACCEPTED scratch proposal only. It never accepts a
review, edits tracked evidence/documents, or substitutes for the archive install.
Every external phase has its own wall-clock bound and retained raw streams.
"""
import argparse
import hashlib
import json
import os
from pathlib import Path
import subprocess
import tempfile
import time

import check_family_contract_coverage as law
import qualification_preview as preview


def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def require(condition, reason):
    if not condition:
        raise ValueError("QUALIFICATION RUN: " + reason)


def json_bytes(value):
    return preview.canonical(value).encode()


def strict_file(path):
    return law.loads_strict_json(path.read_text(), "QUALIFICATION RUN")


def validate_preview_binding(frozen, bound):
    require(set(frozen) == set(bound), "preview field sets differ")
    require({k: v for k, v in frozen.items() if k != "observations_sha256"}
            == {k: v for k, v in bound.items() if k != "observations_sha256"},
            "final source observations changed frozen proposed document bytes")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--expected-commit", required=True)
    parser.add_argument("--proposed-rows", type=Path, required=True)
    parser.add_argument("--output", type=Path, required=True)
    args = parser.parse_args()
    root = law.ROOT.resolve()
    git = lambda *a: subprocess.check_output(["git", *a], cwd=root, text=True).strip()
    require(git("rev-parse", "HEAD") == args.expected_commit, "unexpected source commit")
    require(not git("status", "--porcelain"), "source checkout must be clean")
    tree = git("write-tree")
    output = args.output
    require(output.is_absolute() and output.parent == output.parent.resolve()
            and not output.is_relative_to(root)
            and any(output.parent.is_relative_to(p) for p in
                    (Path(tempfile.gettempdir()).resolve(), Path("/tmp").resolve())),
            "exclusive canonical temporary output required")
    for ancestor in (output.parent, *output.parent.parents):
        require(not any((ancestor / name).exists() for name in
                        (".git", "dune-project", "receipt.json")),
                "output cannot be inside a checkout or publication")
    require(output.name not in ("", ".", ".."), "invalid output leaf")
    proposal = strict_file(args.proposed_rows)
    require(set(proposal) == {"schema", "status", "rows"}
            and proposal["schema"] == "cabol.family.proposed-levels/1"
            and proposal["status"] == "UNACCEPTED", "explicit proposed levels required")
    output.mkdir(mode=0o700)  # Exclusive; a prior candidate is never reused.
    commands = []
    env = dict(os.environ, OUNIT_RUNNER="sequential", CABOL_D123_KEEP_OUTPUTS="1")
    for name in list(env):
        if name.startswith("CABOL_FAMILY_CANDIDATE_") or name in (
                "CABOL_FAMILY_SOURCE_OBSERVATIONS_DIRECTORY",
                "CABOL_FAMILY_DOCUMENT_PREVIEW_DIRECTORY", "CABOL_FAMILY_FROZEN_PREVIEW_DIRECTORY"):
            del env[name]
    attestation = {"schema": "cabol.family.qualification-run/1", "status": "RUNNING-UNACCEPTED",
                   "commit": args.expected_commit, "tree": tree, "commands": commands,
                   "runner_sha256": sha(Path(__file__)), "proposed_rows_input_sha256": sha(args.proposed_rows)}

    def preserve():
        (output / "RUN-UNACCEPTED.json").write_bytes(json_bytes(attestation))

    def run(label, argv, cwd, seconds):
        command = ["timeout", "--kill-after=30s", str(seconds), *map(str, argv)]
        record = {"phase": label, "argv": command, "cwd": str(cwd), "exit": None}
        commands.append(record)
        preserve()
        started = time.monotonic()
        stdout, stderr = output / (label + ".stdout"), output / (label + ".stderr")
        with stdout.open("xb") as out, stderr.open("xb") as err:
            result = subprocess.run(command, cwd=cwd, env=env, stdout=out, stderr=err)
        record.update(exit=result.returncode, elapsed_seconds=time.monotonic() - started,
                      stdout_sha256=sha(stdout), stderr_sha256=sha(stderr))
        preserve()
        require(result.returncode == 0, label + " failed; exact streams retained")
        return stdout

    try:
        preserve()
        (output / "proposed-rows.json").write_bytes(json_bytes(proposal))
        owner = root / "_build/default/test/family/test_live_d123_composition.exe"
        require(owner.is_file(), "build the private native owner through Make first")
        owner_hash = sha(owner)
        description = strict_file(run("archive-install", [owner, "--describe-qualification-closure"], root, 1800))
        require(sha(owner) == owner_hash, "preparing native owner changed")
        require(set(description) == {"schema", "status", "directory", "commit", "tree", "executables"}
                and description["schema"] == "cabol.family.qualification-closure/1"
                and description["status"] == "UNACCEPTED"
                and description["commit"] == args.expected_commit and description["tree"] == tree,
                "archive description differs from exact source")
        closure = Path(description["directory"])
        require(closure == closure.resolve() and closure.is_dir(), "archive directory is not canonical")
        require([r["name"] for r in description["executables"]]
                == ["adabasic", "cardalog", "karda", "pascard"], "archive inventory")
        marker = closure / ".cabol-d123-closure"
        marker_hash = sha(marker)
        def check_closure():
            require(sha(marker) == marker_hash, "real archive marker changed")
            for row in description["executables"]:
                require(set(row) == {"name", "sha256"}, "archive executable shape")
                require(sha(closure / "_build/install/default/bin" / row["name"]) == row["sha256"],
                        "archive executable changed")
        check_closure()
        # The archive-owned @install above remains the original owner path.
        # Only the two uninstalled private executables need this subsequent build.
        run("archive-private-targets", ["dune", "build", "-j", "1",
            "test/family/emit_cell_evidence.exe", "test/family/test_live_d123_composition.exe"], closure, 900)
        check_closure()
        emitter = closure / "_build/default/test/family/emit_cell_evidence.exe"
        exporter = closure / "_build/default/test/family/test_live_d123_composition.exe"
        program_hashes = {str(p): sha(p) for p in (emitter, exporter)}
        attestation.update(compiler_closure=description, marker_sha256=marker_hash,
                           programs=program_hashes)
        env["CAML_LD_LIBRARY_PATH"] = str(closure / "_build/install/default/lib/stublibs") + ":" + env.get("CAML_LD_LIBRARY_PATH", "")
        preliminary = output / "preliminary53"
        run("preliminary53", [emitter, "--unaccepted-directory", preliminary], closure, 120)
        observations = strict_file(preliminary / "cell_evidence.json")
        frozen = output / "frozen-preview"
        preview.write(preview.render(law.load_manifest(), proposal["rows"], observations), frozen)
        frozen_manifest = strict_file(frozen / "UNACCEPTED.json")
        frozen_sha = sha(frozen / "UNACCEPTED.json")
        final = output / "final53"
        run("final53", [emitter, "--unaccepted-directory", final, "--policy-preview", frozen], closure, 120)
        require(sha(frozen / "UNACCEPTED.json") == frozen_sha, "frozen preview changed during observations")
        bound = output / "bound-preview"
        preview.write(preview.render(law.load_manifest(), proposal["rows"],
                                     strict_file(final / "cell_evidence.json")), bound)
        validate_preview_binding(frozen_manifest, strict_file(bound / "UNACCEPTED.json"))
        for row in frozen_manifest["files"]:
            require((frozen / row["path"]).read_bytes() == (bound / row["path"]).read_bytes(),
                    "frozen/bound document bytes differ")
        check_closure()
        for path, digest in program_hashes.items():
            require(sha(Path(path)) == digest, "native observation/export program changed")
        env.update(CABOL_FAMILY_CANDIDATE_PARENT=str(output), CABOL_FAMILY_CANDIDATE_LEAF="candidate-a",
                   CABOL_FAMILY_CANDIDATE_SECOND_LEAF="candidate-b",
                   CABOL_FAMILY_SOURCE_OBSERVATIONS_DIRECTORY=str(final),
                   CABOL_FAMILY_DOCUMENT_PREVIEW_DIRECTORY=str(bound),
                   CABOL_FAMILY_FROZEN_PREVIEW_DIRECTORY=str(frozen))
        run("d123-complete-with-full40", [exporter, "-runner", "sequential"], root, 1800)
        check_closure()
        for path, digest in program_hashes.items():
            require(sha(Path(path)) == digest, "native program changed before completion")
        for leaf in ("candidate-a", "candidate-b"):
            outcome = strict_file(output / (leaf + ".publisher.json"))
            require(outcome.get("status") == "UNACCEPTED" and outcome.get("outcome") == "published"
                    and outcome.get("durability") == {"state": "confirmed", "reason": None},
                    "publisher is incomplete or durability is uncertain; evidence retained")
        require((output / "candidate-a/candidate.json").read_bytes()
                == (output / "candidate-b/candidate.json").read_bytes(), "candidate byte identity")
        require((output / "candidate-a/provenance.json").read_bytes()
                == (output / "candidate-b/provenance.json").read_bytes(), "provenance byte identity")
        attestation["status"] = "UNACCEPTED"
        preserve()
        print("UNACCEPTED candidate pair retained at", output)
    except BaseException as error:
        attestation.update(status="FAILED-INCOMPLETE", error=repr(error))
        preserve()
        raise


if __name__ == "__main__":
    main()
