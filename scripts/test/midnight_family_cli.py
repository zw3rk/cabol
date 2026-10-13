#!/usr/bin/env python3
"""Exercise public family source commands; proving is a separate explicit check."""
import json
import os
from pathlib import Path
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[2]
CASES = [
    ("adabasic", "abas", "ARGUMENT Proposed AS BOOLEAN", "ARGUMENT Proposed AS INTEGER"),
    ("pascard", "pascard", "params proposed: Boolean", "params proposed: Integer"),
    ("karda", "karda", "`accepting;0b;transitionLogic", "`accepting;7;transitionLogic"),
    ("cardalog", "clog", "new_ledger(accepting, boolean, false)", "new_ledger(accepting, boolean, 0)"),
]


def invoke(language, args, expected, structured=True):
    executable = ROOT / f"_build/default/src/{language}/{language}_main.exe"
    result = subprocess.run([str(executable), *map(str, args)], cwd=ROOT,
                            capture_output=True, text=True, timeout=60)
    assert result.returncode == expected, (language, args, result.returncode, result.stdout, result.stderr)
    return json.loads(result.stdout) if structured else result


def main():
    # Keep compiler/provider configuration out of these source-only checks.
    for key in list(os.environ):
        if key.startswith("CABOL_MIDNIGHT_"):
            del os.environ[key]
    outcomes = []
    with tempfile.TemporaryDirectory(prefix="cabol-midnight-family-") as temporary:
        directory = Path(temporary)
        for language, extension, old, new in CASES:
            source = ROOT / f"test/midnight_family/fixtures/boolean_transition.{extension}"
            checked = invoke(language, ["check", source, "--json"], 0)
            assert checked["sourceChecked"] and checked["target"] == "MIDNIGHT-ZKIR-V1"
            assert not checked["compileSucceeded"] and checked["proofVerified"] == "not-requested"
            mismatch = invoke(language, ["check", source, "--target", "CARDANO-UPLC-V3", "--json"], 2)
            assert mismatch["error"]["code"] == "MIDNIGHT-PRODUCT-INPUT"
            invalid = directory / f"invalid.{extension}"
            text = source.read_text()
            assert old in text, (language, "missing invalid-source fixture fragment")
            invalid.write_text(text.replace(old, new, 1))
            rejected = invoke(language, ["check", invalid, "--json"], 2)
            assert rejected["diagnostics"], (language, "missing located source refusal")
            for diagnostic in rejected["diagnostics"]:
                assert diagnostic["span"]["filename"] == str(invalid)
                assert diagnostic["span"]["lineStart"] > 0 and diagnostic["span"]["columnStart"] >= 0
            output = directory / f"bundle-{language}"
            output.mkdir()
            sentinel = output / "sentinel"
            sentinel.write_bytes(b"previous publication")
            failed = invoke(language, ["compile", source, "-o", output,
                                      "--profile", directory / "missing-profile.json", "--json"], 4)
            assert failed["error"]["code"] == "MIDNIGHT-PRODUCT-ENVIRONMENT"
            assert sentinel.read_bytes() == b"previous publication"
            # Existing Cardano source still enters its original language checker.
            legacy = ROOT / f"examples/{language}/shared_signer.{extension}"
            invoke(language, ["check", legacy], 0, structured=False)
            outcomes.append({"frontend": language, "sourceChecked": True,
                             "locatedTypeRefusal": True, "targetMismatchRefused": True,
                             "profileFailurePreservedOutput": True, "cardanoSourceChecked": True})
    print(json.dumps({"outcomes": outcomes, "proofVerified": "not-requested"}))


if __name__ == "__main__":
    main()
