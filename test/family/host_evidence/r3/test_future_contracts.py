"""Independent producer and public-checker Dune contracts."""
from __future__ import annotations

import json
import copy
import hashlib
import subprocess
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[4]
PRODUCER = ROOT / "_build/default/scripts/host_evidence/host_evidence_main.exe"
CONTROL = "test/family/host_evidence/syntax/applications_and_metadata.ml"

import sys
sys.path.insert(0, str(ROOT / "scripts/host_evidence"))
from contract import canonical, strict_bundle


CASES = {
    "ownership_collision_a": (
        "test/family/host_evidence/dune/dir_collision_a/a.ml",
        {"owner": "collision_a", "wrapped": True},
    ),
    "ownership_collision_b": (
        "test/family/host_evidence/dune/dir_collision_b/a.ml",
        {"owner": "collision_b", "wrapped": False},
    ),
    "private_module_visibility": (
        "test/family/host_evidence/dune/private_module/private.ml",
        {"exported": ["visible"], "hidden": ["hidden"]},
    ),
    "copy_origin": (
        "test/family/host_evidence/dune/copy_origin_source/source.ml",
        {"copy_origin": "test/family/host_evidence/dune/copy_origin_source/source.ml",
         "destination": "test/family/host_evidence/dune/copy_origin/copied.ml"},
    ),
    "generated_input": (
        "test/family/host_evidence/dune/context/generated_input.ml",
        {"generated": False, "rule_output": "generated.ml",
         "authenticated_input": "test/family/host_evidence/dune/context/generated_input.ml",
         "recipe": "sha256sum generated_input.ml -> generated.sha256"},
    ),
    "nonempty_flags_standard": (
        "test/family/host_evidence/dune/flags/flags.ml",
        {"standard": True, "flags": ["-w", "-27"]},
    ),
    "installed_client_command": (
        "test/family/host_evidence/dune/installed_harness/client.ml",
        {"installed_client": True, "command": ["ocamlc", "-c", "client.ml"],
         "target": "client.cmo"},
    ),
}


def assert_dune_context(context: dict, expected: dict) -> None:
    """Check the complete context fact, including nested provenance."""
    assert context == complete_context(expected)
    required = {"owner", "wrapper", "exported", "hidden", "copy_origin",
                "destination", "generated", "authenticated_input",
                "rule_output", "recipe", "flags", "command", "target",
                "ownership", "interface_visibility", "copy",
                "installed_command"}
    assert required <= set(context)
    assert isinstance(context.get("ownership"), dict)
    assert isinstance(context.get("interface_visibility"), dict)
    assert isinstance(context.get("copy"), dict)
    assert isinstance(context.get("generated"), dict)
    assert isinstance(context.get("flags"), list)
    assert isinstance(context.get("installed_command"), dict)
    assert isinstance(context["installed_command"].get("argv"), list)


def complete_context(expected: dict) -> dict:
    return {
        **expected,
        "owner": expected.get("owner"),
        "wrapper": expected.get("wrapper", False),
        "exported": expected.get("exported", []),
        "hidden": expected.get("hidden", []),
        "copy_origin": expected.get("copy_origin"),
        "destination": expected.get("destination"),
        "generated": expected.get("generated", False),
        "authenticated_input": expected.get("authenticated_input"),
        "rule_output": expected.get("rule_output"),
        "recipe": expected.get("recipe"),
        "flags": expected.get("flags", []),
        "command": expected.get("command", []),
        "target": expected.get("target"),
        "ownership": {"unit": expected.get("owner"),
                       "wrapper": expected.get("wrapper", False)},
        "interface_visibility": {"exported": expected.get("exported", []),
                                 "hidden": expected.get("hidden", [])},
        "copy": {"source": expected.get("copy_origin"),
                 "destination": expected.get("destination")},
        "generated": {"input": expected.get("authenticated_input"),
                      "output": expected.get("rule_output"),
                      "recipe": expected.get("recipe")},
        "flags": expected.get("flags", []),
        "installed_command": {"argv": expected.get("command", []),
                               "input": expected.get("installed_client")},
    }


def produce(relative: str, report: Path) -> subprocess.CompletedProcess[str]:
    return subprocess.run(
        [str(PRODUCER), "generate", str(ROOT), str(report), relative],
        capture_output=True, text=True, timeout=10)


def checker(relative: str, report: Path) -> subprocess.CompletedProcess[str]:
    return subprocess.run(
        [str(PRODUCER), "check", str(ROOT), str(report), relative],
        capture_output=True, text=True, timeout=10)


def generated_host(relative: str, report: Path) -> dict | None:
    produce(relative, report)
    if not report.exists():
        return None
    return json.loads(report.read_text())["hosts"][0]


def exact_producer_contract(relative: str, expected: dict) -> None:
    with tempfile.TemporaryDirectory() as directory:
        host = generated_host(relative, Path(directory) / "bundle.json")
        if host is None:
            raise AssertionError("producer did not emit a report")
        source_path = ROOT / relative
        source = host["source"]
        strict_bundle({"schema": "host-evidence-bundle-v1", "hosts": [host]})
        assert source["repo_path"] == relative
        assert source["bytes"] == source_path.stat().st_size
        assert source["sha256"] == hashlib.sha256(source_path.read_bytes()).hexdigest()
        git_oid = subprocess.run(
            ["git", "hash-object", str(source_path)], capture_output=True,
            text=True, check=True).stdout.strip()
        assert source["git_oid"] == git_oid
        assert_dune_context(host.get("dune_context"), expected)


def exact_checker_contract(relative: str, expected: dict) -> None:
    with tempfile.TemporaryDirectory() as directory:
        report = Path(directory) / "bundle.json"
        generated_host(relative, report)
        if not report.exists():
            # Keep this checker invocation independent when producer support
            # is still absent.  The exact context assertion remains the
            # owned contract after the public checker has run.
            generated_host(CONTROL, report)
        checked = checker(relative, report)
        host = json.loads(report.read_text())["hosts"][0]

        original = json.loads(report.read_text())
        strict_bundle(original)
        # Each mutation is a paired provenance oracle.  The public checker
        # must reject the report after schema decoding, for the selected
        # source, without relying on a path-only no-host result.
        expected_context = complete_context(expected)
        assert_dune_context(expected_context, expected)
        mutations = {
            "ownership": lambda c: c["ownership"].update(unit="forged"),
            "interface_visibility": lambda c: c["interface_visibility"].update(exported=["forged"]),
            "copy_source": lambda c: c["copy"].update(source="forged.ml"),
            "generated_recipe": lambda c: c["generated"].update(recipe="forged recipe"),
            "effective_flags": lambda c: c.update(flags=["-forged"]),
            "installed_command": lambda c: c.update(installed_command=["forged"]),
        }
        for name, mutate in mutations.items():
            forged = copy.deepcopy(original)
            context = copy.deepcopy(expected_context)
            mutate(context)
            forged["hosts"][0]["dune_context"] = context
            assert context != expected_context, name
            forged_report = Path(directory) / f"{name}.json"
            forged_report.write_bytes(canonical(forged))
            forged_checked = checker(relative, forged_report)
            assert forged_checked.returncode != 0, name

        assert checked.returncode == 0, checked.stderr
        host = original["hosts"][0]
        assert host["source"]["repo_path"] == relative
        assert_dune_context(host.get("dune_context"), expected)


class FutureDuneContracts(unittest.TestCase):
    def test_complete_certificates_are_nonblanket_and_mutation_sensitive(self):
        for name, (_, expected) in CASES.items():
            certificate = complete_context(expected)
            assert_dune_context(certificate, expected)
            self.assertNotEqual(certificate["ownership"], {})
            for field in ("ownership", "interface_visibility", "copy",
                          "generated", "flags", "installed_command"):
                mutated = copy.deepcopy(certificate)
                if isinstance(mutated[field], dict):
                    mutated[field]["forged"] = True
                else:
                    mutated[field] = ["forged"]
                with self.assertRaises(AssertionError):
                    assert_dune_context(mutated, expected)


def add_contract(name: str, relative: str, expected: dict) -> None:
    def producer_test(self: FutureDuneContracts) -> None:
        exact_producer_contract(relative, expected)

    def checker_test(self: FutureDuneContracts) -> None:
        exact_checker_contract(relative, expected)

    producer_test.__name__ = f"test_producer_{name}"
    checker_test.__name__ = f"test_checker_{name}"
    setattr(FutureDuneContracts, producer_test.__name__,
            unittest.expectedFailure(producer_test))
    setattr(FutureDuneContracts, checker_test.__name__,
            unittest.expectedFailure(checker_test))


for _name, (_relative, _expected) in CASES.items():
    add_contract(_name, _relative, _expected)


if __name__ == "__main__":
    unittest.main()
