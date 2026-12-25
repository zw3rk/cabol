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


def invoke(language, args, expected, structured=True, extra_env=None):
    executable = ROOT / ("_build/default/src/cabol.exe" if language == "cabol" else
                         f"_build/default/src/{language}/{language}_main.exe")
    result = subprocess.run([str(executable), *map(str, args)], cwd=ROOT,
                            capture_output=True, text=True, timeout=60,
                            env={**os.environ, **(extra_env or {})})
    assert result.returncode == expected, (language, args, result.returncode, result.stdout, result.stderr)
    return json.loads(result.stdout) if structured else result


def map_routes(directory):
    """Check selection through public commands, not direct adapter calls.

    Generic disclosed writes must keep entering the map adapter. Privacy must
    enter the combined adapter and reject same-entry declaration shadowing.
    """
    fixtures = ROOT / "test/midnight_family/fixtures"
    extensions = {"cabol": "cabol", "adabasic": "abas", "pascard": "pas",
                  "karda": "karda", "cardalog": "clog"}
    c1 = json.loads((fixtures / "map_family_cases_v1.json").read_text())
    c1_sources = {row["frontend"]: ROOT / row["source"] for row in c1["languages"]}
    outcomes = []
    for language, extension in extensions.items():
        sources = [c1_sources[language]] + [fixtures / f"{name}.{extension}" for name in (
            "map_accounting", "map_private_accounting", "map_transfer", "map_cross_cell_transfer")]
        for source in sources:
            checked = invoke(language, ["check", source, "--json"], 0,
                             extra_env={"CABOL_MIDNIGHT_MAP_READS": "1"})
            assert checked["sourceChecked"] and checked["target"] == "MIDNIGHT-ZKIR-V1"
            assert not checked["compileSucceeded"] and checked["proofVerified"] == "not-requested"
        if language in {"adabasic", "pascard", "karda"}:
            source = fixtures / f"map_private_accounting.{extension}"
            text = source.read_text()
            old, new = {"adabasic": ("LocalSecret", "Amount"),
                        "pascard": ("derivedKey", "amount"),
                        "karda": ("localSecret", "amount")}[language]
            assert old in text
            if language == "karda":
                # Valid repetition across entries scopes the shared public name;
                # the same-entry privacy collision must still be rejected.
                text = text.replace("initialize:{[k;v]", "initialize:{[k;amount]")
                text = text.replace("disclosedInsert[`balances;k;v]",
                                    "disclosedInsert[`balances;k;amount]")
                text = text.replace("publicUint64[`v]", "publicUint64[`amount]")
            invalid = directory / f"privacy-shadow.{extension}"
            invalid.write_text(text.replace(old, new))
            rejected = invoke(language, ["check", invalid, "--json"], 2,
                              extra_env={"CABOL_MIDNIGHT_MAP_READS": "1"})
            assert rejected["diagnostics"]
            assert all(d["span"]["filename"] == str(invalid) and d["span"]["lineStart"] > 0
                       for d in rejected["diagnostics"])
        outcomes.append({"frontend": language, "mapSourceRoutes": ["c1", "c2", "c3", "c4", "c5"],
                         "privacyShadowRefusalChecked": language in {"adabasic", "pascard", "karda"}})
    return outcomes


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
            # (adabasic/cardalog shared_signer examples were deleted when
            # those frontends changed syntax; use their current signer
            # examples instead.)
            legacy_rel = {
                "adabasic": "examples/adabasic/spending_signer.abas",
                "cardalog": "examples/cardalog/spending_paid_to.clog",
            }.get(language, f"examples/{language}/shared_signer.{extension}")
            legacy = ROOT / legacy_rel
            invoke(language, ["check", legacy], 0, structured=False)
            outcomes.append({"frontend": language, "sourceChecked": True,
                             "locatedTypeRefusal": True, "targetMismatchRefused": True,
                             "profileFailurePreservedOutput": True, "cardanoSourceChecked": True})
        map_outcomes = map_routes(directory)
    print(json.dumps({"outcomes": outcomes, "mapOutcomes": map_outcomes,
                      "proofVerified": "not-requested"}))


if __name__ == "__main__":
    main()
