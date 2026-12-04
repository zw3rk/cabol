#!/usr/bin/env python3
import copy
import importlib.util
import json
import sys
import tempfile
from pathlib import Path

WT = Path("/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv4-a2-20260812")
CHECKER = WT / "scripts/test/family/check_language_sample_parity.py"
spec = importlib.util.spec_from_file_location("parity_a2", CHECKER)
assert spec and spec.loader
mod = importlib.util.module_from_spec(spec)
sys.modules[spec.name] = mod
spec.loader.exec_module(mod)

base = mod.load_json(WT / "test/family/language_sample_parity.json")
with tempfile.TemporaryDirectory(prefix="mv4-a2-manager-") as td:
    root = Path(td)
    sample = mod.fixture_sample(root, "pascard", "FC01", 0)

    # A real promotion cannot enter the same validation path used by fixtures.
    mod.validate_example_sample(sample, root, "pascard", "FC01", fixture=True)
    try:
        mod.validate_example_sample(sample, root, "pascard", "FC01")
    except mod.AuditError as exc:
        assert "requires the fixture flag" in str(exc)
    else:
        raise AssertionError("real example unexpectedly accepted")
    print("NOT-PROMOTABLE: valid v3 sample is rejected unless private fixture=True")

    # Arbitrary public argv literals are accepted when placeholder counts survive.
    changed = copy.deepcopy(sample)
    for vector in changed["vectors"].values():
        vector["runtime_route"]["argv"].insert(6, "--bogus-public-shape")
        vector["execution_binding_digest"] = mod.binding_digest(
            vector["artifact_group_digest"], vector["typed_input"],
            vector["runtime_route"])
    mod.validate_example_sample(changed, root, "pascard", "FC01", fixture=True)
    print("FALSE-GREEN route: arbitrary ordered literal accepted as a public route")

    # The source-review roles can point at unrelated lines in the implementation.
    changed = copy.deepcopy(sample)
    lines = (root / changed["source_review"]["implementation"]).read_text().splitlines()
    first = next((i for i, line in enumerate(lines, 1) if "def main" in line), None)
    second = next((i for i, line in enumerate(lines, 1) if "if op == \"version\"" in line), None)
    assert first and second and first != second
    changed["source_review"]["parser"] = {"line": first, "column": 0, "snippet": "def main"}
    changed["source_review"]["consumer"] = {"line": second, "column": 0, "snippet": "if op == \"version\""}
    mod.validate_example_sample(changed, root, "pascard", "FC01", fixture=True)
    print("FALSE-GREEN Unit review: unrelated implementation lines accepted as parser/consumer")

    # No opposite-substitution implementation exists at all.
    source_text = CHECKER.read_text()
    assert "opposite" not in source_text and "substitut" not in source_text
    print("MISSING: no opposite binding execution path")

    # The checker hard-codes the current boundary instead of separating it.
    assert "M-V4 boundary must preserve exactly 0 example / 16 test-only cells" in source_text
    print("NOT-GENERIC: validate_manifest hard-codes 0/16 instead of separate assertion")

print("manager structured attempt-2 false-green controls: PASS")
