"""Differential test on the identical Flat input in pluc and the Lean workspace."""
from pathlib import Path
import subprocess
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[1]


def cases():
    def inner(tokens):
        return f"Map [(B #aa, Map [{tokens}])]"

    def amount(n):
        return inner(f"(B #01, I {n})")

    yield "Map []", 0
    yield inner("(B #00, I 1)"), 0
    yield inner("(B #00, I 1), (B #01, I -5)"), -5
    yield "Map [(B #, Map [(B #, I 3)]), (B #aa, Map [(B #01, I 42)])]", 42
    for n in [1, -(2**127), 2**127 - 1]:
        yield amount(n), n
    for n in [0, -(2**127) - 1, 2**127]:
        yield amount(n), None
    for tokens in ["", "(B #01, I 2), (B #01, I 3)", "(B #02, I 2), (B #01, I 1)",
                   "(I 1, I 3)", "(B #01, B #00)", f"(B #{'01' * 33}, I 1)"]:
        yield inner(tokens), None
    for other in ["aa", "00", "ff" * 33]:
        yield f"Map [(B #aa, Map [(B #01, I 2)]), (B #{other}, Map [(B #02, I 1)])]", None
    yield "Map [(B #aa, I 3)]", None
    yield "Map [(I 2, Map [(B #01, I 1)])]", None
    yield "I 3", None


def main(workspace):
    flats, expected = [], []
    for data, value in cases():
        source = ("(program 1.1.0 [(builtin lookupCoin) (con bytestring #aa) "
                  f"(con bytestring #01) [(builtin unValueData) (con data ({data}))]])")
        flat = subprocess.run(["pluc", "--echo", "--output-format", "flat"],
                              input=source.encode(), stdout=subprocess.PIPE,
                              timeout=20, check=True).stdout
        with tempfile.NamedTemporaryFile(suffix=".flat") as fp:
            fp.write(flat)
            fp.flush()
            proc = subprocess.run(["pluc", "--input-format", "flat", fp.name],
                                  capture_output=True, timeout=20)
        if value is None:
            valid = proc.returncode == 6 and b"Evaluation error: unValueData:" in proc.stderr
        else:
            valid = proc.returncode == 0 and proc.stdout.decode().strip() == (
                f"(program 1.1.0 (con integer {value}))")
        if not valid:
            raise SystemExit(f"pluc mismatch for {data}: {proc!r}")
        flats.append(flat.hex())
        expected.append("error" if value is None else str(value))
    proc = subprocess.run([ROOT / "scripts/run_lake_timeout.sh", "180", "--", "lake",
                           "env", "lean", "--run", ROOT / "test/blaster_prep_cek/ValueFlat.lean",
                           *flats], cwd=workspace, text=True, stdout=subprocess.PIPE, check=True)
    if proc.stdout.splitlines() != expected:
        raise SystemExit(f"Lean mismatch: {proc.stdout!r}, expected {expected!r}")
    print(f"PV11 Flat differential passed for {len(flats)} Values")


if __name__ == "__main__":
    main(sys.argv[1])
