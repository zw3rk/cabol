"""Check the same source-level policy on standalone and batch compilation."""

import json
from pathlib import Path
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[2]
CLI = ROOT / "_build/default/src/cabol.exe"
VESTING = ROOT / "comparison/v3-bench/contracts/cabol/vesting.cabol"


def check(directory):
    src = directory / "input"
    src.mkdir()
    output = directory / "output"
    output.mkdir()
    template = VESTING.read_text()
    texts = {}
    for mode in ("ON", "OFF"):
        file = src / (mode + ".cabol")
        file.write_text(template.replace("       DATA DIVISION.",
                                         f"       CHECKING LEDGER-CONTEXT IS {mode}.\n"
                                         "       DATA DIVISION."))
        for command, path, args in [
            ("compile", directory / (mode + ".uplc"), [file, "-o", directory / (mode + ".uplc")]),
            ("batch", output / (mode + ".uplc"), ["--output-dir", output, src]),
        ]:
            result = subprocess.run([CLI, command, "--source-map", *args],
                                    text=True, capture_output=True, timeout=30)
            passed = result.returncode == 0 and path.is_file() and path.stat().st_size > 0
            if not passed:
                raise RuntimeError(f"{command} {mode} rc={result.returncode} "
                                   f"{result.stdout} {result.stderr}")
            source_map = json.loads(Path(str(path) + ".map").read_text())
            expected = ["ledger-context"] if mode == "OFF" else []
            if source_map.get("unchecked", []) != expected:
                raise RuntimeError(f"{command} {mode} incorrect source map policy")
            if texts.setdefault(mode, path.read_bytes()) != path.read_bytes():
                raise RuntimeError(f"{mode} standalone and batch artifact mismatch")
        file.unlink()
    if texts["ON"] == texts["OFF"]:
        raise RuntimeError("ledger checks had no effect on generated code")
    print("PASS standalone and batch check policy")


if __name__ == "__main__":
    with tempfile.TemporaryDirectory() as tmp:
        check(Path(tmp))
