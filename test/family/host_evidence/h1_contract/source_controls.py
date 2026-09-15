"""Fresh bounded source observations, retained separately from certificates."""
from dataclasses import dataclass
import json
import os
from pathlib import Path
import subprocess

from identities import canonical
from source_oracle import CapturedFile, CommandObservation
from stage2_controls import validate_reviewed_scope, validate_import_references, validate_absence_control
from compilation_inputs import compiled_unit_index, validate_compilation_imports


@dataclass(frozen=True)
class SourceObservation:
    key: str
    parsed: bytes
    typed: bytes
    compilation: bytes
    emitted_interface: bytes
    bindings: bytes


@dataclass(frozen=True)
class SourceAbsenceObservation:
    decision_id: str
    parsed: bytes
    stdout: bytes
    stderr: bytes
    returncode: int


@dataclass(frozen=True)
class SourceObservations:
    authority_ref: str
    scratch: Path
    fixtures: tuple[SourceObservation, ...]
    imports: tuple[tuple[str, bytes], ...]
    support_units: tuple[tuple[str, bytes], ...]
    installed_sources: tuple[tuple[str, bytes], ...]
    predefined: bytes
    pattern_inventory: bytes
    absences: tuple[SourceAbsenceObservation, ...]
    pattern_refusals: tuple[SourceAbsenceObservation, ...]
    compiler_environments: tuple[tuple[str, bytes], ...]
    pattern_blockers: tuple[tuple[str, bytes, bytes, bytes, int], ...]
    commands: tuple[CommandObservation, ...]
    files: tuple[CapturedFile, ...]

    def fixture(self, key):
        rows = [row for row in self.fixtures if row.key == key]
        blockers = [row for row in self.pattern_blockers if row[0] == key]
        if blockers:
            _, parsed, stdout, stderr, returncode = blockers[0]
            return {"parse": json.loads(parsed), "stdout": stdout, "stderr": stderr, "returncode": returncode}
        if len(rows) != 1:
            raise ValueError("UNREGISTERED_SOURCE_CONTROL")
        row = rows[0]
        return {"parse": json.loads(row.parsed), "typed": json.loads(row.typed),
                "compilation": json.loads(row.compilation), "emitted_interface": json.loads(row.emitted_interface), "bindings": json.loads(row.bindings)}

    def unchanged(self):
        catalogues = [c.stdout for c in self.commands if c.argv[-1:] == ("predefined",)]
        inventories = [c.stdout for c in self.commands if len(c.argv) >= 2 and
                       c.argv[-2] == "parse" and Path(c.argv[-1]).name == "parsetree.mli"]
        return catalogues == [self.predefined] and inventories == [self.pattern_inventory] and all(file.unchanged() for file in self.files)


def prepare_source_controls(authority, scratch):
    """No candidate, decision verdict or mutation registry enters this function."""
    if not authority.unchanged():
        raise ValueError("AUTHORITY_CHANGED")
    scratch = Path(scratch).resolve()
    scratch.mkdir(parents=True, exist_ok=True)
    if any(scratch.iterdir()):
        raise ValueError("FRESH_SCRATCH_REQUIRED")
    config = authority.config()
    environment = os.environ.copy()
    for variable in ("OCAMLPARAM", "OCAMLLIB", "OCAMLPATH"):
        environment.pop(variable, None)
    commands = []
    log = scratch / "commands"
    log.mkdir()

    def run(argv, cwd, expected_status=0):
        result = subprocess.run([str(arg) for arg in argv], cwd=cwd, env=environment,
                                capture_output=True, timeout=10)
        observed = CommandObservation(tuple(map(str, argv)), str(cwd), result.stdout, result.stderr, result.returncode)
        index = len(commands)
        commands.append(observed)
        (log / f"{index:03d}.stdout").write_bytes(result.stdout)
        (log / f"{index:03d}.stderr").write_bytes(result.stderr)
        (log / f"{index:03d}.json").write_bytes(canonical({"argv": observed.argv, "cwd": observed.cwd, "returncode": observed.returncode}))
        if result.returncode != expected_status:
            raise ValueError("SOURCE_CONTROL_FAILED: " + repr(observed))
        return result.stdout

    ocamlc = Path(config["toolchain"]["ocamlc"]["path"])
    if run([ocamlc, "-version"], scratch) != b"5.3.0\n":
        raise ValueError("OCAML_VERSION_MISMATCH")
    probe_source = authority.source("probe")
    (scratch / "stage2_probe.ml").write_bytes(probe_source.data)
    probe = scratch / "stage2_probe"
    library = Path(config["toolchain"]["compiler_library"]["path"])
    runtime = Path(config["toolchain"]["ocamlrun"]["path"])
    run([ocamlc, "-w", "-a", "-I", library.parent, library, "stage2_probe.ml", "-o", probe], scratch)
    def probe_run(args, cwd):
        return run([runtime, probe, *args], cwd)
    pattern_inventory = probe_run(["parse", config["toolchain"]["parsetree"]["path"]], scratch)
    predefined = probe_run(["predefined"], scratch)
    from predefined import catalogue_facts
    if catalogue_facts(predefined) != json.loads(authority.source("predefined_catalogue").data):
        raise ValueError("PREDEFINED_CATALOGUE_FACTS")
    imported = tuple((item.name, probe_run(["imports", item.cmi.path], scratch)) for item in authority.imports)
    support_units = tuple((item.name, probe_run(["imports", item.cmi.path], scratch)) for item in authority.support_units)
    units = compiled_unit_index({name: json.loads(raw) for name, raw in imported},
                                {name: json.loads(raw) for name, raw in support_units})
    installed_sources = tuple((item.name, probe_run(["parse", item.mli.path], scratch)) for item in authority.imports)
    def observe(key, source_key, flags=()):
        source = authority.source(source_key)
        directory = scratch / key
        directory.mkdir(parents=True)
        name = Path(source.repo_path).name
        (directory / name).write_bytes(source.data)
        parsed = probe_run(["parse", name], directory)
        run([ocamlc, "-w", "-a", *flags, "-bin-annot", "-c", name], directory)
        typed = probe_run(["typed", str(Path(name).with_suffix(".cmti" if name.endswith(".mli") else ".cmt"))], directory)
        compilation = probe_run(["compilation", str(Path(name).with_suffix(".cmti" if name.endswith(".mli") else ".cmt"))], directory)
        emitted_interface = probe_run(["imports", str(Path(name).with_suffix(".cmi"))], directory)
        validate_compilation_imports(json.loads(compilation), json.loads(emitted_interface), units)
        bindings = probe_run(["bindings", str(Path(name).with_suffix(".cmti" if name.endswith(".mli") else ".cmt"))], directory)
        return SourceObservation(key, parsed, typed, compilation, emitted_interface, bindings)

    def decoded(observation):
        return {"parse": json.loads(observation.parsed), "typed": json.loads(observation.typed), "compilation": json.loads(observation.compilation), "bindings": json.loads(observation.bindings)}

    fixture_observations = []
    pattern_blockers = []
    enrolled_patterns = set()
    controls = [("import_control", {"source": "import_references", "witness": "import_decisions"}), *config["fixtures"].items()]
    for key, fixture in controls:
        facts = json.loads(authority.source(fixture["witness"]).data)
        selected_path = authority.source(fixture["source"]).repo_path
        witness_directory = Path(authority.source(fixture["witness"]).repo_path).parent
        # Earlier accepted witnesses use paths relative to their own directory;
        # the pattern tranche records repository-relative paths explicitly.
        if facts["source"] != selected_path and str(witness_directory / facts["source"]) != selected_path:
            raise ValueError("SOURCE_WITNESS_SELECTION")
        if fixture.get("mode") == "pattern_blocker":
            source = authority.source(fixture["source"])
            directory = scratch / key
            directory.mkdir()
            name = Path(source.repo_path).name
            (directory / name).write_bytes(source.data)
            parsed = probe_run(["parse", name], directory)
            run([ocamlc, "-w", "-a", "-color", "never", "-error-style", "short", "-c", name], directory, expected_status=2)
            refusal = commands[-1]
            if (json.loads(parsed) != facts["parse"] or refusal.stdout or refusal.stderr.decode() != facts["stderr"]
                or list(directory.glob("*.cmt")) or list(directory.glob("*.cmo"))):
                raise ValueError("PATTERN_EXTENSION_BLOCKER")
            enrolled_patterns.update(n["constructor"] for n in json.loads(parsed)["nodes"] if n["constructor"].startswith("Ppat_"))
            pattern_blockers.append((key, parsed, refusal.stdout, refusal.stderr, refusal.returncode))
            continue
        observation = observe(key, fixture["source"])
        if key == "import_control":
            validate_import_references(decoded(observation), {name: json.loads(raw) for name, raw in imported}, facts)
        elif fixture.get("mode") in ("patterns", "identity_patterns"):
            from pattern_controls import validate_pattern_facts
            validate_pattern_facts(facts, decoded(observation), {name: json.loads(raw) for name, raw in imported})
            if fixture["mode"] == "patterns":
                enrolled_patterns.update(n["constructor"] for n in json.loads(observation.parsed)["nodes"] if n["constructor"].startswith("Ppat_"))
        else:
            validate_reviewed_scope(facts, decoded(observation))
        fixture_observations.append(observation)
    from pattern_inventory import validate_constructor_inventory
    from source_schema import CONSTRUCTORS
    validate_constructor_inventory(json.loads(pattern_inventory),
        {name for name in CONSTRUCTORS if name.startswith("Ppat_")}, enrolled_patterns)
    for key, flags in (("predefined_controls", ()), ("predefined_no_stdlib", ("-nopervasives", "-nostdlib"))):
        observation = observe(key, key, flags)
        if flags and [row["unit_name"] for row in json.loads(observation.compilation)["imports"]] != ["Predefined_no_stdlib"]:
            raise ValueError("PREDEFINED_UNEXPECTED_IMPORT")
        fixture_observations.append(observation)
    refusal_facts = json.loads(authority.source("pattern_refusal").data)
    source = authority.source("negative_patterns")
    if source.repo_path != refusal_facts["source"]:
        raise ValueError("PATTERN_REFUSAL_SOURCE")
    directory = scratch / "pattern_refusal"
    directory.mkdir()
    name = Path(source.repo_path).name
    (directory / name).write_bytes(source.data)
    parsed = probe_run(["parse", name], directory)
    run([ocamlc, "-w", "-a", "-color", "never", "-error-style", "short", "-c", name], directory, expected_status=2)
    refusal = commands[-1]
    if (refusal.stdout or refusal.stderr.decode() != refusal_facts["stderr"] or
        any(directory.glob("*.cmt")) or any(directory.glob("*.cmo")) or any(directory.glob("*.cmi"))):
        raise ValueError("PATTERN_OR_REFUSAL")
    pattern_refusals = (SourceAbsenceObservation("incompatible_or_pattern", parsed, refusal.stdout, refusal.stderr, refusal.returncode),)
    absences = []
    absence_facts = json.loads(authority.source("absence_decisions").data)
    for index, spec in enumerate(absence_facts["controls"]):
        source = authority.source(Path(spec["negative"]["file"]).stem)
        directory = scratch / "absences" / str(index)
        directory.mkdir(parents=True)
        name = Path(source.repo_path).name
        (directory / name).write_bytes(source.data)
        parsed = probe_run(["parse", name], directory)
        run([ocamlc, "-w", "-a", "-color", "never", "-error-style", "short", "-c", name], directory, expected_status=2)
        refusal = commands[-1]
        if list(directory.glob("*.cmt")) or list(directory.glob("*.cmti")):
            raise ValueError("ABSENCE_HAS_TYPED_ARTIFACT")
        positive = observe(f"absence_positive/{index}", Path(spec["positive"]["file"]).stem)
        validate_absence_control(spec, {"parse": json.loads(parsed), "typed": None,
            "returncode": refusal.returncode, "stdout": refusal.stdout.decode(), "stderr": refusal.stderr.decode()}, decoded(positive))
        absences.append(SourceAbsenceObservation(spec["decision_id"], parsed, refusal.stdout, refusal.stderr, refusal.returncode))
        fixture_observations.append(positive)
    from compiler_environments import validate_compiler_environments
    compiler_environments = []
    compiler_facts = json.loads(authority.source("compiler_environments").data)
    for key, facts in compiler_facts.items():
        source_key = {"existential": "pattern_additions", "patterns": "pattern_matrix"}[key]
        if authority.source(source_key).repo_path != facts["source"]:
            raise ValueError("COMPILER_ENVIRONMENT_SOURCE")
        observation = observe("compiler_environment/" + key, source_key)
        witness = validate_compiler_environments(facts, decoded(observation))
        compiler_environments.append((key, canonical(witness)))
        fixture_observations.append(observation)
    if not authority.unchanged():
        raise ValueError("AUTHORITY_CHANGED")
    files = tuple(CapturedFile.capture(path) for path in sorted(scratch.rglob("*")) if path.is_file())
    return SourceObservations(authority.authority_ref, scratch, tuple(fixture_observations), imported, support_units, installed_sources, predefined, pattern_inventory,
                              tuple(absences), pattern_refusals, tuple(compiler_environments), tuple(pattern_blockers), tuple(commands), files)
