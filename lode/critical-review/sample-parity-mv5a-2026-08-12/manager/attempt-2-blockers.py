#!/usr/bin/env python3
import copy
import importlib.util
import sys
import tempfile
from pathlib import Path

WT = Path("/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv5a-20260812")
sys.path.insert(0, str(WT / "scripts/test/family"))
import sample_parity_schema as schema

spec = importlib.util.spec_from_file_location(
    "mv5a_tests", WT / "test/family/test_sample_parity_schema.py")
assert spec and spec.loader
tests = importlib.util.module_from_spec(spec)
sys.modules[spec.name] = tests
spec.loader.exec_module(tests)

expected_prefixes = {
    language: ("dune", "exec", "--no-build", "--", language)
    for language in schema.LANGUAGES
}
bad = [
    (profile.id, profile.executable_prefix, expected_prefixes[profile.language])
    for profile in schema.ROUTE_PROFILES.values()
    if profile.executable_prefix != expected_prefixes[profile.language]
]
print(f"PREFIX-MISMATCH profiles={len(bad)}")
for profile_id, actual, expected in bad:
    print(f"- {profile_id}: actual={actual!r} expected={expected!r}")

assert "pascard.eval.v1" in schema.ROUTE_PROFILES
main_source = (WT / "src/pascard/pascard_main.ml").read_text()
assert '| _ :: "eval" ::' not in main_source
print("INVENTED-EXECUTABLE: pascard.eval.v1 exists but PasCard parser has no eval selector")

with tempfile.TemporaryDirectory(prefix="mv5a-planned-") as td:
    root = Path(td)
    manifest = tests.make_manifest(root, four_languages=False)
    vector = manifest["cells"][0]["samples"][0]["vectors"][0]
    vector["input"] = {"kind": "unit", "cli_tokens": ["--input-unit"]}
    vector["runtime_profile"] = "pascard.native.evidence.v1"
    try:
        schema.validate_manifest_v3_generic(manifest, root)
    except schema.SchemaValidationError as exc:
        print(f"PLANNED-FUTURE-REJECTED: {exc}")
    else:
        raise AssertionError("planned future evidence profile unexpectedly validated")

for profile_id in (
    "adabasic.native.evidence.v1",
    "pascard.native.evidence.v1",
    "cardalog.native.evidence.v1",
):
    profile = schema.ROUTE_PROFILES[profile_id]
    assert profile.role == "diagnostic"
    print(f"WRONG-ROLE: {profile_id} role={profile.role!r}; cannot serve vector runtime authority")
