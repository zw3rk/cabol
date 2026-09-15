"""Finite trusted Git authority and independently prepared compiler controls.

The certificate builder is deliberately absent from this module. The oracle
compares each decoded claim with pinned source anchors and fresh compiler-libs
observations, including the nonselected declarations in this tiny source.
"""
from dataclasses import dataclass
import hashlib
import json
import os
from pathlib import Path
import stat
import subprocess

from identities import canonical, identity, record
from schema import Certificate
from checker_contract import Accepted, Rejected

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[3]
PIN = "b785f87c0a17d97e4984c4339e9bb1c9fac0b561"


def sha(data):
    return hashlib.sha256(data).hexdigest()


@dataclass(frozen=True)
class PhysicalSource:
    repo_path: str
    git_mode: str
    git_oid: str
    data: bytes
    mount: str
    role: str

    def wire(self):
        return record("physical_sources", repo_path=self.repo_path, git_mode=self.git_mode,
                      git_oid=self.git_oid, sha256=sha(self.data), bytes=len(self.data))


@dataclass(frozen=True)
class CapturedFile:
    path: Path
    data: bytes
    mode: str

    @classmethod
    def capture(cls, path):
        return cls(path.resolve(), path.read_bytes(),
                   "100755" if path.stat().st_mode & stat.S_IXUSR else "100644")

    def unchanged(self):
        return self.path.is_file() and self == CapturedFile.capture(self.path)


@dataclass(frozen=True)
class Authority:
    repo: Path
    commit: str
    tree: str
    manifest: bytes
    sources: tuple[PhysicalSource, ...]
    trusted_files: tuple[CapturedFile, ...]
    tools: tuple[CapturedFile, ...]
    authority_ref: str
    toolchain_ref: str

    def config(self):
        return json.loads(self.manifest)

    def source(self, key):
        relative = self.config()["sources"][key]["repo_path"]
        return next(source for source in self.sources if source.repo_path == relative)

    def tool(self, name):
        return Path(self.config()["toolchain"][name]["path"])


@dataclass(frozen=True)
class CommandObservation:
    argv: tuple[str, ...]
    cwd: str
    stdout: bytes
    stderr: bytes
    returncode: int


@dataclass(frozen=True)
class Observations:
    authority_ref: str
    scratch: Path
    parsed: bytes
    typed: bytes
    dune: bytes
    commands: tuple[CommandObservation, ...]
    files: tuple[CapturedFile, ...]

    def output(self, relative):
        path = (self.scratch / relative).resolve()
        return next(file for file in self.files if file.path == path)


def git(repo, *args):
    result = subprocess.run(["git", "-C", str(repo), *args], capture_output=True, timeout=10)
    if result.returncode:
        raise ValueError("AUTHORITY_GIT_FAILURE: " + result.stderr.decode(errors="replace"))
    return result.stdout


def load_authority(repo, pin, fixture_manifest):
    """External pin/manifest, never a candidate's choice of tree or file root."""
    if not isinstance(pin, str) or len(pin) != 40 or any(c not in "0123456789abcdef" for c in pin):
        raise ValueError("EXACT_COMMIT_REQUIRED")
    repo = Path(repo).resolve()
    manifest_path = Path(fixture_manifest).resolve()
    raw = manifest_path.read_bytes()
    from schema import load_contract_json
    manifest = load_contract_json(raw)
    if manifest["stage"] != 1 or manifest["complete_h1"] is not False:
        raise ValueError("STAGE1_MANIFEST_REQUIRED")
    commit = git(repo, "rev-parse", "--verify", pin + "^{commit}").decode().strip()
    tree = git(repo, "rev-parse", pin + "^{tree}").decode().strip()
    if commit != pin or manifest["pin"] != {"commit": commit, "tree": tree}:
        raise ValueError("AUTHORITY_PIN_MISMATCH")
    sources = []
    mounts = set()
    for entry in manifest["sources"].values():
        relative = entry["repo_path"]
        from schema import path
        path(relative)
        path(entry["mount"])
        if entry["mount"] in mounts:
            raise ValueError("DUPLICATE_MOUNT")
        mounts.add(entry["mount"])
        listing = git(repo, "ls-tree", "-z", pin, "--", relative)
        prefix, separator, listed_path = listing.rstrip(b"\0").partition(b"\t")
        if not separator or listed_path.decode() != relative:
            raise ValueError("AUTHORITY_SOURCE_MISSING")
        mode, kind, oid = prefix.decode().split()
        if kind != "blob" or mode not in ("100644", "100755"):
            raise ValueError("AUTHORITY_SOURCE_MODE")
        data = git(repo, "cat-file", "blob", oid)
        if {"git_mode": mode, "git_oid": oid, "sha256": sha(data), "bytes": len(data)} != entry["identity"]:
            raise ValueError("AUTHORITY_SOURCE_IDENTITY")
        live = repo / relative
        if live.is_symlink() or not live.is_file() or live.read_bytes() != data:
            raise ValueError("AUTHORITY_SOURCE_BYTES")
        live_mode = "100755" if live.stat().st_mode & stat.S_IXUSR else "100644"
        if live_mode != mode:
            raise ValueError("AUTHORITY_SOURCE_MODE")
        sources.append(PhysicalSource(relative, mode, oid, data, entry["mount"], entry["role"]))
    tools = []
    for name in ("ocamlc", "ocamlobjinfo", "dune"):
        entry = manifest["toolchain"][name]
        binary = CapturedFile.capture(Path(entry["path"]))
        if sha(binary.data) != entry["sha256"] or binary.mode != "100755":
            raise ValueError("AUTHORITY_TOOLCHAIN_MISMATCH")
        tools.append(binary)
    trusted = tuple(CapturedFile.capture(path) for path in (manifest_path, HERE / "source_facts.json", HERE / "decisions.json"))
    for file in trusted[1:]:
        if sha(file.data) != manifest["witnesses"][file.path.name]:
            raise ValueError("AUTHORITY_WITNESS_MISMATCH")
    toolchain_ref = identity("toolchain", manifest["toolchain"])
    authority_ref = identity("authority", {"commit": commit, "tree": tree,
                                           "manifest_sha256": sha(raw), "toolchain": toolchain_ref})
    return Authority(repo, commit, tree, raw, tuple(sources), trusted, tuple(tools), authority_ref, toolchain_ref)


def integrity_error(authority, observations):
    if observations.authority_ref != authority.authority_ref:
        return "OBSERVATION_AUTHORITY_MISMATCH"
    for source in authority.sources:
        live = authority.repo / source.repo_path
        mode = "100755" if live.is_file() and live.stat().st_mode & stat.S_IXUSR else "100644"
        if live.is_symlink() or not live.is_file() or live.read_bytes() != source.data or mode != source.git_mode:
            return "AUTHORITY_SOURCE_CHANGED"
    if not all(file.unchanged() for file in authority.trusted_files + authority.tools):
        return "AUTHORITY_INPUT_CHANGED"
    if not all(file.unchanged() for file in observations.files):
        return "OBSERVATION_CHANGED"
    return None


def prepare_controls(authority, scratch):
    """Run once, before constructing any candidate. Requires controller lease."""
    from dune_oracle import observe_dune
    scratch = Path(scratch).resolve()
    scratch.mkdir(parents=True, exist_ok=True)
    if any(scratch.iterdir()):
        raise ValueError("FRESH_SCRATCH_REQUIRED")
    commands = []
    environment = os.environ.copy()
    environment["PATH"] = os.pathsep.join(dict.fromkeys(str(authority.tool(name).parent)
        for name in ("ocamlc", "ocamlobjinfo", "dune"))) + os.pathsep + environment.get("PATH", "")
    for variable in ("OCAMLPARAM", "OCAMLLIB", "OCAMLPATH", "DUNE_PROFILE", "DUNE_BUILD_DIR"):
        environment.pop(variable, None)

    def run(argv, cwd, timeout=10):
        result = subprocess.run([str(arg) for arg in argv], cwd=cwd, env=environment,
                                capture_output=True, timeout=timeout)
        observation = CommandObservation(tuple(map(str, argv)), str(cwd), result.stdout, result.stderr, result.returncode)
        commands.append(observation)
        if result.returncode:
            raise ValueError("CONTROL_FAILED: " + repr(observation))
        return result.stdout

    ocamlc, dune = authority.tool("ocamlc"), authority.tool("dune")
    if run([ocamlc, "-version"], scratch).strip() != b"5.3.0":
        raise ValueError("OCAML_VERSION_MISMATCH")
    if run([dune, "--version"], scratch).strip() != b"3.18.2":
        raise ValueError("DUNE_VERSION_MISMATCH")
    for source in authority.sources:
        destination = scratch / source.mount
        destination.parent.mkdir(parents=True, exist_ok=True)
        destination.write_bytes(source.data)
        destination.chmod(0o755 if source.git_mode == "100755" else 0o644)
    control = scratch / "control"
    run([ocamlc, "-w", "-a", "-I", "+compiler-libs", "ocamlcommon.cma",
         "compiler_probe.ml", "-o", "compiler_probe"], control)
    source = control / "stage1_direct.ml"
    parsed = run([control / "compiler_probe", "parse", source], control)
    expected = json.loads(authority.trusted_files[1].data)
    if json.loads(parsed) != expected["parse"]:
        raise ValueError("PARSETREE_CONTROL_CONTRADICTION")
    run([ocamlc, "-bin-annot", "-c", "stage1_direct.ml"], control)
    typed = run([control / "compiler_probe", "typed", "stage1_direct.cmt"], control)
    if json.loads(typed) != expected["typed"]:
        raise ValueError("TYPEDTREE_CONTROL_CONTRADICTION: " + typed.decode())
    dune_facts = observe_dune(authority, scratch, run)
    # Freeze every file in the isolated control workspace, including sources,
    # outputs, raw Dune logs and probe. No observation is loaded from a candidate.
    files = tuple(CapturedFile.capture(path) for path in sorted(scratch.rglob("*"))
                  if path.is_file() and not path.is_symlink())
    return Observations(authority.authority_ref, scratch, parsed, typed,
                        canonical(dune_facts), tuple(commands), files)


def source_graph(authority):
    """Independent reviewed source facts, not a constructed certificate.

    Return source-addressed semantic facts for comparison. ID construction lives
    in stage1.py; this inventory contains no candidate IDs or output reports.
    """
    return json.loads(authority.trusted_files[1].data)


def check_source(authority, observations, cert, selection):
    if type(selection) is not str or selection != authority.config()["subjects"][0]["subject_id"]:
        return Rejected("selection", "UNREGISTERED_FIXTURE", selection, selection)
    fact = authority.config()["subjects"][0]["fact_id"]
    error = integrity_error(authority, observations)
    if error:
        return Rejected("semantic", error, selection, fact)
    wire = cert.wire()
    if wire["authority_ref"] != authority.authority_ref or wire["toolchain_ref"] != authority.toolchain_ref:
        return Rejected("semantic", "SOURCE_FACT_MISMATCH", selection, fact)
    facts = source_graph(authority)
    if json.loads(observations.parsed) != facts["parse"] or json.loads(observations.typed) != facts["typed"]:
        return Rejected("semantic", "SOURCE_CONTROL_MISMATCH", selection, fact)
    from semantic_inventory import source_inventory
    actual = source_inventory(wire)
    expected = facts["inventory"]
    # Check complete source slice including the unselected 'other' declaration.
    if actual["reference"]["target"] != expected["reference"]["target"]:
        return Rejected("semantic", "WRONG_REFERENCE_TARGET", selection, fact)
    if actual != expected:
        return Rejected("semantic", "SOURCE_FACT_MISMATCH", selection, fact)
    source = authority.source("direct").wire()
    if source not in wire["physical_sources"]:
        return Rejected("semantic", "SOURCE_FACT_MISMATCH", selection, fact)
    from authority_inventory import check_common_inventory
    if not check_common_inventory(authority, observations, cert):
        return Rejected("semantic", "SOURCE_FACT_MISMATCH", selection, fact)
    return Accepted(selection, (fact,))


def retain_controls(authority, observations, destination):
    """Prepare a complete immutable bundle, then publish it atomically once."""
    from evidence_store import EvidenceFile, publish_bundle
    destination = Path(destination)
    destination = destination.parent.resolve() / destination.name
    scratch = observations.scratch.resolve()
    if destination == scratch or scratch in destination.parents:
        raise ValueError("EVIDENCE_MUST_OUTLIVE_SCRATCH")
    error = integrity_error(authority, observations)
    if error:
        raise ValueError(error)
    bundle = {}
    commands = []
    for index, command in enumerate(observations.commands):
        stdout = f"commands/{index:03d}.stdout"
        stderr = f"commands/{index:03d}.stderr"
        bundle[stdout] = EvidenceFile(command.stdout)
        bundle[stderr] = EvidenceFile(command.stderr)
        commands.append({"argv": command.argv, "cwd": command.cwd, "returncode": command.returncode,
                         "stdout": stdout, "stdout_sha256": sha(command.stdout),
                         "stderr": stderr, "stderr_sha256": sha(command.stderr)})
    files = []
    for captured in observations.files:
        relative = str(captured.path.relative_to(scratch))
        bundle["files/" + relative] = EvidenceFile(captured.data, captured.mode)
        files.append({"path": relative, "bytes": len(captured.data),
                      "sha256": sha(captured.data), "mode": captured.mode})
    raw_observations = []
    for name, raw in (("parsetree.json", observations.parsed), ("typedtree.json", observations.typed),
                      ("dune-observations.json", observations.dune)):
        bundle[name] = EvidenceFile(raw)
        raw_observations.append({"path": name, "bytes": len(raw), "sha256": sha(raw)})
    authority_inputs = []
    for captured in authority.trusted_files:
        name = "authority/" + captured.path.name
        bundle[name] = EvidenceFile(captured.data)
        authority_inputs.append({"path": name, "bytes": len(captured.data), "sha256": sha(captured.data)})
    receipt = {"schema": "host-evidence-h1-stage1-controls-v1", "stage": 1, "complete_h1": False,
               "evidence_kind": "raw-controls", "qualification": "not-evaluated",
               "authority_ref": authority.authority_ref, "toolchain_ref": authority.toolchain_ref,
               "commit": authority.commit, "tree": authority.tree, "repo": str(authority.repo),
               "scratch": str(observations.scratch), "commands": commands, "files": files,
               "observations": raw_observations, "authority_inputs": authority_inputs}
    bundle["receipt.json"] = EvidenceFile(canonical(receipt) + b"\n")
    publish_bundle(destination, bundle)
