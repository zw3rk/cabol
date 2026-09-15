"""Pinned source/import authority for Stage 2; no candidate supplies an input."""
from dataclasses import dataclass
import json
from pathlib import Path
import stat

from identities import identity
from schema import digest, enum, exact, fields, integer, load_contract_json, path as relative_path, string
from source_oracle import CapturedFile, PhysicalSource, git, sha

PIN = "bf20dd20b073d9ef5a8c20936786b8f1b096e849"


@dataclass(frozen=True)
class ImportPin:
    name: str
    mli: CapturedFile
    cmi: CapturedFile


@dataclass(frozen=True)
class SupportUnitPin:
    """A compiled dependency, not a source-facing module import or export."""
    name: str
    mli: CapturedFile
    cmi: CapturedFile


@dataclass(frozen=True)
class SourceAuthority:
    repo: Path
    commit: str
    tree: str
    manifest: bytes
    sources: tuple[tuple[str, PhysicalSource], ...]
    imports: tuple[ImportPin, ...]
    support_units: tuple[SupportUnitPin, ...]
    files: tuple[CapturedFile, ...]
    authority_ref: str
    toolchain_ref: str

    def config(self):
        return load_contract_json(self.manifest)

    def source(self, key):
        return dict(self.sources)[key]

    def unchanged(self):
        return all(file.unchanged() for file in self.files)


def file_pin(file):
    return {"path": str(file.path), "sha256": sha(file.data), "bytes": len(file.data), "mode": file.mode}


def load_source_authority(repo, pin, manifest_path):
    repo, manifest_path = Path(repo).resolve(), Path(manifest_path).resolve()
    raw = manifest_path.read_bytes()
    config = load_contract_json(raw)
    exact(config, ("stage", "complete_h1", "pin", "sources", "imports", "support_units", "toolchain", "fixtures"))
    if config["stage"] != 2 or config["complete_h1"] is not False:
        raise ValueError("AUTHORITY_STAGE")
    digest(pin, 40)
    commit = git(repo, "rev-parse", "--verify", pin + "^{commit}").decode().strip()
    tree = git(repo, "rev-parse", pin + "^{tree}").decode().strip()
    if commit != pin or config["pin"] != {"commit": commit, "tree": tree}:
        raise ValueError("AUTHORITY_PIN")
    files = [CapturedFile.capture(manifest_path)]
    sources = []
    for key, entry in config["sources"].items():
        fields(repo_path=relative_path, git_mode=enum("100644", "100755"), git_oid=lambda v: digest(v, 40),
               sha256=digest, bytes=integer, role=enum("source", "witness", "probe"))(entry)
        listing = git(repo, "ls-tree", "-z", pin, "--", entry["repo_path"])
        prefix, separator, named_path = listing.rstrip(b"\0").partition(b"\t")
        if not separator or named_path.decode() != entry["repo_path"]:
            raise ValueError("AUTHORITY_SOURCE_MISSING")
        mode, kind, oid = prefix.decode().split()
        if kind != "blob" or mode not in ("100644", "100755"):
            raise ValueError("AUTHORITY_SOURCE_MODE")
        raw_source = git(repo, "cat-file", "blob", oid)
        if (mode, oid, sha(raw_source), len(raw_source)) != (entry["git_mode"], entry["git_oid"], entry["sha256"], entry["bytes"]):
            raise ValueError("AUTHORITY_SOURCE_IDENTITY")
        live = repo / entry["repo_path"]
        if live.is_symlink() or not live.is_file() or live.read_bytes() != raw_source:
            raise ValueError("AUTHORITY_SOURCE_BYTES")
        if ("100755" if live.stat().st_mode & stat.S_IXUSR else "100644") != mode:
            raise ValueError("AUTHORITY_SOURCE_MODE")
        files.append(CapturedFile.capture(live))
        sources.append((key, PhysicalSource(entry["repo_path"], mode, oid, raw_source, live.name, entry["role"])))

    def captured(entry):
        fields(path=string, sha256=digest, bytes=integer, mode=enum("100644", "100755"))(entry)
        if not Path(entry["path"]).is_absolute():
            raise ValueError("AUTHORITY_ABSOLUTE_INPUT_REQUIRED")
        file = CapturedFile.capture(Path(entry["path"]))
        if file_pin(file) != entry:
            raise ValueError("AUTHORITY_INSTALLED_INPUT")
        files.append(file)
        return file

    imports = []
    for name, entry in config["imports"].items():
        exact(entry, ("mli", "cmi"))
        imports.append(ImportPin(name, captured(entry["mli"]), captured(entry["cmi"])))
    support_units = []
    for name, entry in config["support_units"].items():
        string(name)
        exact(entry, ("mli", "cmi"))
        support_units.append(SupportUnitPin(name, captured(entry["mli"]), captured(entry["cmi"])))
    exact(config["toolchain"], ("version", "ocamlc", "ocamlrun", "parsetree", "typedtree", "compiler_library"))
    if config["toolchain"]["version"] != "5.3.0":
        raise ValueError("AUTHORITY_OCAML_VERSION")
    for key in ("ocamlc", "ocamlrun", "parsetree", "typedtree", "compiler_library"):
        captured(config["toolchain"][key])
    for fixture in config["fixtures"].values():
        exact(fixture, ("source", "witness", "mode"))
        if fixture["source"] not in dict(sources) or fixture["witness"] not in dict(sources) or fixture["mode"] not in ("typed", "patterns", "identity_patterns", "pattern_blocker"):
            raise ValueError("AUTHORITY_FIXTURE")
    toolchain_ref = identity("source-toolchain", config["toolchain"])
    authority_ref = identity("source-authority", {"commit": commit, "tree": tree,
        "manifest_sha256": sha(raw), "toolchain": toolchain_ref})
    return SourceAuthority(repo, commit, tree, raw, tuple(sources), tuple(imports), tuple(support_units),
                           tuple(files), authority_ref, toolchain_ref)
