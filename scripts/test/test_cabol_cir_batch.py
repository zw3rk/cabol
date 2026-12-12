"""Check the same source-level policy on standalone and batch compilation."""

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
    for mode in ("ON", "OFF"):
        file = src / (mode + ".cabol")
        file.write_text(template.replace("       DATA DIVISION.",
                                         f"       CHECKING LEDGER-CONTEXT IS {mode}.\n"
                                         "       DATA DIVISION."))
        for command, path, args in [
            ("compile", directory / (mode + ".uplc"), [file, "-o", directory / (mode + ".uplc")]),
            ("batch", output / (mode + ".uplc"), ["--output-dir", output, src]),
        ]:
            result = subprocess.run([CLI, command, "--backend=cardano-ir", *args],
                                    text=True, capture_output=True, timeout=30)
            if mode == "ON":
                passed = result.returncode == 0 and path.is_file() and path.stat().st_size > 0
            else:
                passed = (result.returncode != 0 and not path.exists() and
                          "[CABOL-CHECK-ROUTE]" in result.stdout + result.stderr)
            if not passed:
                raise RuntimeError(f"{command} {mode} rc={result.returncode} "
                                   f"{result.stdout} {result.stderr}")
        file.unlink()
    print("PASS standalone and batch check policy")


if __name__ == "__main__":
    with tempfile.TemporaryDirectory() as tmp:
        check(Path(tmp))
