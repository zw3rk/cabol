#!/usr/bin/env python3
"""Validate machine-readable CABOL Blaster manifest metadata."""

import json
import sys


class ManifestError(Exception):
    pass


def fail(message):
    raise ManifestError(message)


def object_member(parent, key):
    value = parent.get(key)
    if not isinstance(value, dict):
        fail(f"manifest {key} must be an object")
    return value


def list_member(parent, key):
    value = parent.get(key)
    if not isinstance(value, list):
        fail(f"manifest {key} must be a list")
    return value


def string_member(parent, key, label="manifest"):
    value = parent.get(key)
    if not isinstance(value, str) or not value:
        fail(f"{label} {key} must be a non-empty string")
    return value


def nonnegative_integer_member(parent, key, label="manifest"):
    value = parent.get(key)
    if not isinstance(value, int) or isinstance(value, bool) or value < 0:
        fail(f"{label} {key} must be a non-negative integer")
    return value


def string_list_member(parent, key, label="manifest"):
    values = parent.get(key)
    if not isinstance(values, list):
        fail(f"{label} {key} must be a list")
    seen = set()
    for value in values:
        if not isinstance(value, str) or not value:
            fail(f"{label} {key} must contain non-empty strings")
        if value in seen:
            fail(f"{label} {key} has duplicate entry {value!r}")
        seen.add(value)
    return values


def unique_by_theorem(entries, key):
    by_name = {}
    for entry in entries:
        if not isinstance(entry, dict):
            fail(f"manifest {key} entries must be objects")
        theorem = entry.get("theorem")
        if not isinstance(theorem, str) or not theorem:
            fail(f"manifest {key} entry is missing theorem: {entry!r}")
        if theorem in by_name:
            fail(f"manifest {key} has duplicate theorem {theorem!r}")
        by_name[theorem] = entry
    return by_name


def validate_source_location(location, label):
    if not isinstance(location, dict):
        fail(f"{label} sourceLocation must be an object")

    filename = location.get("filename")
    if not isinstance(filename, str) or not filename:
        fail(f"{label} sourceLocation filename must be a non-empty string")

    for key in ("lineStart", "lineEnd", "columnStart", "columnEnd"):
        value = location.get(key)
        # DEF-G-11: bool is an int subclass — reject it like the
        # nonnegative_integer_member check above does.
        if not isinstance(value, int) or isinstance(value, bool):
            fail(f"{label} sourceLocation {key} must be an integer")

    if location["lineStart"] <= 0:
        fail(f"{label} sourceLocation lineStart must be positive")
    if location["lineEnd"] < location["lineStart"]:
        fail(f"{label} sourceLocation lineEnd must be >= lineStart")
    if location["columnStart"] < 0:
        fail(f"{label} sourceLocation columnStart must be nonnegative")
    if location["columnEnd"] < location["columnStart"]:
        fail(f"{label} sourceLocation columnEnd must be >= columnStart")


def validate_artifact_path(path, key, suffix):
    if not isinstance(path, str) or not path:
        fail(f"manifest artifacts {key} must be a non-empty string")
    if not path.startswith("artifacts/"):
        fail(f"manifest artifacts {key} must be under artifacts/")
    if not path.endswith(suffix):
        fail(f"manifest artifacts {key} must end with {suffix}")


def validate_parameter(parameter, label):
    if not isinstance(parameter, dict):
        fail(f"{label} parameter entry must be an object")

    normalized = {}
    for key in ("name", "usage", "leanName", "leanType"):
        value = parameter.get(key)
        if not isinstance(value, str) or not value:
            fail(f"{label} parameter {key} must be a non-empty string")
        normalized[key] = value

    return (
        normalized["name"].upper(),
        normalized["usage"],
        normalized["leanName"],
        normalized["leanType"],
    )


def parameter_registry(parameters, label):
    if not isinstance(parameters, list):
        fail(f"{label} parameters must be a list")

    by_name = {}
    for parameter in parameters:
        key = validate_parameter(parameter, label)
        name_key = key[0]
        if name_key in by_name:
            fail(f"{label} parameter {parameter.get('name')!r} is duplicated")
        by_name[name_key] = key
    return by_name


def validate_source_and_artifacts(manifest):
    source = object_member(manifest, "source")
    source_filename = string_member(source, "filename", "manifest source")

    artifacts = object_member(manifest, "artifacts")
    validate_artifact_path(artifacts.get("uplc"), "uplc", ".uplc")
    validate_artifact_path(artifacts.get("flat"), "flat", ".flat")
    validate_artifact_path(
        artifacts.get("singleCborHex"),
        "singleCborHex",
        ".single-cbor.hex",
    )

    return source_filename


def validate_proof_preparation(manifest):
    proof = object_member(manifest, "proofPreparation")
    recursive_uplc = proof.get("recursiveUplc")
    recursive_list_walker = proof.get("recursiveListWalker")
    if not isinstance(recursive_uplc, bool):
        fail("manifest proofPreparation recursiveUplc must be a boolean")
    if not isinstance(recursive_list_walker, bool):
        fail(
            "manifest proofPreparation recursiveListWalker must be a boolean"
        )
    prepared_phase = string_member(
        proof, "preparedPhase", "manifest proofPreparation")
    allowed_phases = {
        "nonrecursive",
        "recursive-uplc",
        "recursive-list-walker",
    }
    if prepared_phase not in allowed_phases:
        fail("manifest proofPreparation preparedPhase has unknown value")
    if recursive_list_walker and not recursive_uplc:
        fail(
            "manifest proofPreparation recursiveListWalker requires "
            "recursiveUplc"
        )
    if recursive_list_walker:
        expected_phase = "recursive-list-walker"
    elif recursive_uplc:
        expected_phase = "recursive-uplc"
    else:
        expected_phase = "nonrecursive"
    if prepared_phase != expected_phase:
        fail(
            "manifest proofPreparation preparedPhase does not match "
            "recursive flags"
        )
    for key in ("uplcTextBytes", "uplcTextLines", "uplcBuiltinCount"):
        nonnegative_integer_member(proof, key, "manifest proofPreparation")


def validate_blaster_dependencies(manifest):
    dependencies = object_member(manifest, "blasterDependencies")
    expected = {
        "PlutusCoreBlaster": (
            "https://github.com/input-output-hk/PlutusCoreBlaster",
            "0cc9b4604afc33eb3df9c1d44faeeadf63044869",
        ),
        "CardanoLedgerApiBlaster": (
            "https://github.com/input-output-hk/CardanoLedgerApiBlaster",
            "577e3eb03b5be09354cfdb1c0d0c12e9e16541a0",
        ),
        "Lean-blaster": (
            "https://github.com/input-output-hk/Lean-blaster",
            "402f6d22c1fc42e6e26255faac77e15b2450e4ab",
        ),
    }
    for name, (expected_url, expected_rev) in expected.items():
        dependency = object_member(dependencies, name)
        url = string_member(
            dependency, "url", f"manifest blasterDependencies {name}")
        rev = string_member(
            dependency, "rev", f"manifest blasterDependencies {name}")
        if url != expected_url:
            fail(f"manifest blasterDependencies {name} url mismatch")
        if rev != expected_rev:
            fail(f"manifest blasterDependencies {name} rev mismatch")


def validate_build_metadata(manifest):
    lean = object_member(manifest, "lean")
    root_target = string_member(lean, "rootTarget", "manifest lean")
    build_targets = string_list_member(lean, "buildTargets", "manifest lean")

    expected_targets = {
        "CabolBlaster.Spec",
        "CabolBlaster.Prepared",
        "CabolBlaster.Obligations",
        "CabolBlaster.Theorems",
        "CabolBlaster.Diagnostics",
        "CabolBlaster.Optimize",
    }
    missing_targets = expected_targets - set(build_targets)
    if missing_targets:
        fail(
            "manifest lean.buildTargets missing expected targets "
            f"{sorted(missing_targets)!r}"
        )

    if root_target != "CabolBlaster":
        fail("manifest lean.rootTarget must be 'CabolBlaster'")

    requirements = object_member(manifest, "requirements")
    runner = string_member(requirements, "runner", "manifest requirements")
    if runner != "scripts/run_blaster_manifest.sh":
        fail(
            "manifest requirements runner must be "
            "scripts/run_blaster_manifest.sh"
        )

    required_commands = string_list_member(
        requirements, "requiredCommands", "manifest requirements")
    expected_commands = {"lake", "git", "cvc5", "z3"}
    missing_commands = expected_commands - set(required_commands)
    if missing_commands:
        fail(
            "manifest requirements requiredCommands missing expected commands "
            f"{sorted(missing_commands)!r}"
        )

    nix_fallback = string_member(
        requirements, "nixFallback", "manifest requirements")
    if "lake" not in nix_fallback:
        fail("manifest requirements nixFallback must mention lake")

    timeout_env = string_member(
        requirements, "wallClockTimeoutEnv", "manifest requirements")
    if timeout_env != "BLASTER_LAKE_TIMEOUT_SECONDS":
        fail(
            "manifest requirements wallClockTimeoutEnv must be "
            "BLASTER_LAKE_TIMEOUT_SECONDS"
        )


def validate_manifest(manifest):
    if not isinstance(manifest, dict):
        fail("manifest root must be an object")

    theorems = list_member(manifest, "theorems")
    if not all(isinstance(name, str) and name for name in theorems):
        fail("manifest theorems must contain non-empty strings")

    source_theorems = list_member(manifest, "sourceTheorems")
    declarations = list_member(manifest, "theoremDeclarations")
    diagnostics = list_member(manifest, "theoremDiagnostics")
    theorem_parameters = list_member(manifest, "theoremParameters")
    source_filename = validate_source_and_artifacts(manifest)
    validate_proof_preparation(manifest)
    validate_blaster_dependencies(manifest)
    validate_build_metadata(manifest)

    source_by_name = unique_by_theorem(source_theorems, "sourceTheorems")
    declaration_by_name = unique_by_theorem(
        declarations, "theoremDeclarations")
    diagnostic_by_name = unique_by_theorem(diagnostics, "theoremDiagnostics")

    expected_names = set(theorems)
    for key, by_name in (
        ("sourceTheorems", source_by_name),
        ("theoremDeclarations", declaration_by_name),
        ("theoremDiagnostics", diagnostic_by_name),
    ):
        names = set(by_name)
        if names != expected_names:
            fail(
                f"manifest {key} theorem names {sorted(names)!r} "
                f"do not match theorems {sorted(expected_names)!r}"
            )

    source_parameter_registry = {}
    for theorem, source in source_by_name.items():
        lean_name = source.get("leanName")
        if not isinstance(lean_name, str) or not lean_name:
            fail(f"source theorem {theorem!r} is missing leanName")

        source_location = source.get("sourceLocation")
        validate_source_location(source_location, f"source theorem {theorem!r}")
        if source_location.get("filename") != source_filename:
            fail(f"source theorem {theorem!r} sourceLocation filename mismatch")

        lean_theorem = object_member(source, "leanTheorem")
        if lean_theorem.get("module") != "CabolBlaster.Theorems":
            fail(f"source theorem {theorem!r} has bad leanTheorem module")
        if lean_theorem.get("name") != lean_name:
            fail(f"source theorem {theorem!r} leanTheorem name mismatch")

        source_diagnostic = object_member(source, "diagnostics")
        if source_diagnostic.get("module") != "CabolBlaster.Obligations":
            fail(f"source theorem {theorem!r} has bad diagnostics module")

        source_parameters = parameter_registry(
            source.get("parameters"),
            f"source theorem {theorem!r}",
        )
        for name_key, parameter in source_parameters.items():
            existing = source_parameter_registry.get(name_key)
            if existing is not None and existing != parameter:
                fail(
                    f"source theorem {theorem!r} parameter "
                    f"{parameter[0]!r} conflicts with another theorem"
                )
            source_parameter_registry[name_key] = parameter

        declaration = declaration_by_name[theorem]
        declaration_location = declaration.get("sourceLocation")
        validate_source_location(
            declaration_location, f"theorem declaration {theorem!r}")
        if declaration_location != source_location:
            fail(f"theorem declaration {theorem!r} sourceLocation mismatch")
        if declaration.get("module") != "CabolBlaster.Theorems":
            fail(f"theorem declaration {theorem!r} has bad module")
        if declaration.get("name") != lean_name:
            fail(f"theorem declaration {theorem!r} Lean name mismatch")
        if declaration.get("leanName") != lean_name:
            fail(f"theorem declaration {theorem!r} legacy leanName mismatch")

        diagnostic = diagnostic_by_name[theorem]
        diagnostic_location = diagnostic.get("sourceLocation")
        validate_source_location(
            diagnostic_location, f"theorem diagnostic {theorem!r}")
        if diagnostic_location != source_location:
            fail(f"theorem diagnostic {theorem!r} sourceLocation mismatch")
        if diagnostic.get("module") != "CabolBlaster.Obligations":
            fail(f"theorem diagnostic {theorem!r} has bad module")
        for key in (
            "validContext",
            "sourceHypotheses",
            "hypotheses",
            "goal",
            "obligation",
        ):
            value = source_diagnostic.get(key)
            if not isinstance(value, str) or not value:
                fail(f"source theorem {theorem!r} diagnostics missing {key}")
            if diagnostic.get(key) != value:
                fail(f"theorem diagnostic {theorem!r} {key} mismatch")

    top_parameter_registry = parameter_registry(
        theorem_parameters, "manifest theoremParameters")
    if top_parameter_registry != source_parameter_registry:
        fail(
            "manifest theoremParameters do not match sourceTheorems parameters"
        )


def load_manifest(path):
    try:
        with open(path, encoding="utf-8") as handle:
            return json.load(handle)
    except json.JSONDecodeError as exc:
        fail(f"invalid Blaster manifest JSON: {exc}")
    except OSError as exc:
        fail(f"unable to read Blaster manifest: {exc}")


def main(argv):
    if len(argv) != 2:
        print("usage: validate_blaster_manifest.py MANIFEST", file=sys.stderr)
        return 2
    try:
        validate_manifest(load_manifest(argv[1]))
    except ManifestError as exc:
        print(exc, file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv))
