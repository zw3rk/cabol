#!/usr/bin/env python3
import copy
import hashlib
import importlib.util
import json
import os
import sys
import tempfile
from pathlib import Path

WORKTREE = Path("/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv4-a1-20260812")
CHECKER = WORKTREE / "scripts/test/family/check_language_sample_parity.py"

spec = importlib.util.spec_from_file_location("parity_checker", CHECKER)
assert spec and spec.loader
checker = importlib.util.module_from_spec(spec)
sys.modules[spec.name] = checker
spec.loader.exec_module(checker)


def recompute_sample(sample):
    for group_id, group in sample["artifact_groups"].items():
        digest = checker.canonical_digest({"id": group_id, **group})
        for vector in sample["vectors"]:
            if vector["artifact_group"] != group_id:
                continue
            vector["artifact_group_digest"] = digest
            vector["execution_binding_digest"] = checker.canonical_digest({
                "id": vector["id"],
                "artifact_group": group_id,
                "artifact_group_digest": digest,
                "runtime_route": vector["runtime_route"],
                "typed_input": checker.v3_binding_identity(vector["typed_input"]),
                "expected": vector["expected"],
                "kind": vector["kind"],
            })


base = json.loads((WORKTREE / "test/family/language_sample_parity.json").read_text())
with tempfile.TemporaryDirectory(prefix="parity-manager-false-green-") as tmp:
    root = Path(tmp)
    fixture = checker._make_fixture_manifest(base, root)

    invalid_authorities = []
    for cell in fixture["cells"]:
        sample = cell["samples"][0]
        if "invalid_source" in sample:
            invalid_authorities.append((cell["language"], cell["cell"]))
        for group in sample["artifact_groups"].values():
            if "invalid_source" in group:
                invalid_authorities.append((cell["language"], cell["cell"]))
        for vector in sample["vectors"]:
            if "invalid_source" in vector:
                invalid_authorities.append((cell["language"], cell["cell"]))
    assert not invalid_authorities
    print("FALSE-GREEN invalid-source: schema accepts 16/16 with no invalid-source authority")

    unit_cells = 0
    for cell in fixture["cells"]:
        sample = cell["samples"][0]
        changed = False
        for group in sample["artifact_groups"].values():
            review = group.get("source_review")
            if review is None:
                continue
            unit_cells += 1
            changed = True
            for key in ("parser_seam", "consumption_seam", "positive_semantics", "negative_semantics"):
                review[key] = "PROGRAM="
        if changed:
            recompute_sample(sample)
    cells = checker.validate_manifest(fixture, root)
    assert len(cells) == 16 and unit_cells == 6
    print(f"FALSE-GREEN Unit review: all four seam patterns replaced by generic contract marker in {unit_cells} groups; manifest accepted")

    saved_path = os.environ.get("PATH", "")
    os.environ["PATH"] = str(root) + os.pathsep + saved_path
    supervisor = checker.V3ProcessSupervisor()
    supervisor.install()
    try:
        first = cells[0]
        result = checker.v3_run_root(
            [(first["language"], first["cell"], first["samples"][0])],
            root, supervisor, "manager-origin-seam")
    finally:
        supervisor.restore()
        os.environ["PATH"] = saved_path
    receipt = result["observations"][0]["receipt"]
    envelope = result["observations"][0]["envelope"]
    missing = {"artifact_group_id", "vector_id", "artifact_group_digest", "execution_binding_digest"} - set(receipt)
    assert len(missing) == 4 and not (set(envelope) - {"receipt"}) & set(receipt)
    print("FALSE-GREEN origin receipt: missing=" + ",".join(sorted(missing)))
    print("manager structured false-green controls: PASS")
