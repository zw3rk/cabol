#!/usr/bin/env python3
import copy
import importlib.util
import sys
import tempfile
from pathlib import Path

WT = Path("/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv5a-20260812")
sys.path.insert(0, str(WT / "scripts/test/family"))

spec = importlib.util.spec_from_file_location("mv5a_tests", WT / "test/family/test_sample_parity_schema.py")
assert spec and spec.loader
tests = importlib.util.module_from_spec(spec)
sys.modules[spec.name] = tests
spec.loader.exec_module(tests)
schema = sys.modules["sample_parity_schema"]

def accept(label, manifest, root):
    try:
        schema.validate_manifest_v3_generic(manifest, root)
    except schema.SchemaValidationError as exc:
        print(f"REJECTED {label}: {exc}")
    else:
        print(f"FALSE-GREEN {label}: accepted")

with tempfile.TemporaryDirectory(prefix="mv5a-manager-") as td:
    root = Path(td)

    manifest = tests.make_manifest(root)
    sample = manifest["cells"][0]["samples"][0]
    sample["sources"][0]["length"] += 1
    group_id = next(iter(sample["artifact_groups"]))
    sample["artifact_groups"][group_id]["sources"][0]["length"] += 1
    accept("fictional-source-bytes", manifest, root)

    manifest = tests.make_manifest(root)
    sample = manifest["cells"][0]["samples"][0]
    group_id = next(iter(sample["artifact_groups"]))
    outputs = sample["artifact_groups"][group_id]["outputs"]
    outputs["artifact"]["fact"]["path"] = "outputs/not-the-profile-artifact.bin"
    outputs["map"]["fact"]["path"] = "outputs/not-the-profile-map.bin"
    accept("arbitrary-natural-output-paths", manifest, root)

    manifest = tests.make_manifest(root)
    manifest["cells"][0]["language"] = "invented"
    sample = manifest["cells"][0]["samples"][0]
    group_id = next(iter(sample["artifact_groups"]))
    sample["artifact_groups"][group_id]["compile_profile"] = "pascard.compile.v1"
    sample["vectors"][0]["runtime_profile"] = "pascard.check.v1"
    # This one should reject on language/profile disagreement. Show that an unknown
    # cell alone does not.
    accept("unknown-language", manifest, root)

    manifest = tests.make_manifest(root)
    manifest["cells"][0]["cell"] = "INVENTED"
    accept("unknown-cell", manifest, root)

    manifest = tests.make_manifest(root)
    sample = manifest["cells"][0]["samples"][0]
    group_id = next(iter(sample["artifact_groups"]))
    sample["artifact_groups"][group_id]["compile_profile"] = "pascard.check.v1"
    sample["artifact_groups"][group_id]["outputs"] = {}
    accept("non-compile-profile-as-compile", manifest, root)

    manifest = tests.make_manifest(root)
    sample = manifest["cells"][0]["samples"][0]
    sample["vectors"][0]["runtime_profile"] = "pascard.compile.v1"
    accept("compile-profile-as-runtime", manifest, root)

    manifest = tests.make_manifest(root, second_sample=True)
    (root / "vectors" / "different.json").write_bytes(b"different\n")
    replacement = tests.file_fact("vectors/different.json", b"different\n")
    for cell in manifest["cells"]:
        if cell["cell"] == "FC01":
            cell["samples"][1]["vectors"][0]["id"] = "FC01-vector"
            cell["samples"][1]["vectors"][0]["input"] = copy.deepcopy(replacement)
    accept("second-sample-consistent-fc-divergence", manifest, root)

    manifest = tests.make_manifest(root)
    sample = manifest["cells"][0]["samples"][0]
    group_id = next(iter(sample["artifact_groups"]))
    outputs = sample["artifact_groups"][group_id]["outputs"]
    outputs["map"] = copy.deepcopy(outputs["artifact"])
    accept("output-role-alias", manifest, root)

    manifest = tests.make_manifest(root)
    sample = manifest["cells"][0]["samples"][0]
    group_id = next(iter(sample["artifact_groups"]))
    sample["artifact_groups"][group_id]["cost"] = {
        "kind": "measured", "cpu": 1, "memory": 2,
        "provenance": {"kind": "invented", "id": "ceremonial"},
    }
    accept("arbitrary-cost-provenance-kind", manifest, root)

print("PROFILE PREFIXES")
for profile_id, profile in schema.ROUTE_PROFILES.items():
    print(profile_id, profile.tokens)
