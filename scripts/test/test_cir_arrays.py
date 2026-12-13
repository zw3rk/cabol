"""Fixed OCCURS arrays on the opt-in Cardano IR route.

Compiles the shipped array contracts and generated indexed read/write
cases with both backends and evaluates them with the pinned evaluator:
the cardano-ir route must agree with legacy-cps on accept/reject,
including out-of-range indices (reject on both routes).
"""
import argparse
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "comparison/v3-bench"))
import vectors as V
sys.path.insert(0, str(ROOT / "scripts/test"))
from test_cabol_cir_parity import add_legacy_argument, exe_for_backend, resolve_legacy_cli  # noqa: E402
from cost import contexts as C

TEMPLATE = (ROOT / "test/contracts/array_assign_test.cabol").read_text()
LINKAGE_SRC = (ROOT / "test/contracts/array_test.cabol").read_text()


def ws_source(body, extra_ws=""):
    src = TEMPLATE.split("PROCEDURE DIVISION.")[0]
    if extra_ws:
        src = src.replace("01 EXPECTED", extra_ws + "       01 EXPECTED")
    return src + "PROCEDURE DIVISION.\n       MAIN-LOGIC.\n" + body + \
        "\n       END CONTRACT ARRAY-ASSIGN-TEST.\n"


def arg(datum):
    ctx = V.ctx(
        inputs=[V.txin(V.txout(V.addr_script(V.SCRIPT_HASH), 5000))],
        rng=C.interval_closed_from(1),
        redeemer=C.Constr(0, (C.b(b"x"),)),
        info=V.spending(datum))
    return C.render_arg(ctx)


def compile_backend(exe, backend, src_text, directory, tag):
    src = directory / (tag + ".cabol")
    out = directory / (tag + ".uplc")
    src.write_text(src_text)
    run = subprocess.run([exe, "compile", "-I", str(ROOT / "copybooks"),
                          "--backend=" + backend, str(src), "-o", str(out)],
                         capture_output=True, text=True, timeout=60)
    return run, out


def evaluate(pluc, uplc, a):
    run = subprocess.run([pluc, "--timeout", "20", str(uplc), "--arg", a],
                         text=True, capture_output=True, timeout=60)
    accepted = run.returncode == 0 and "(con unit ())" in run.stdout
    rejected = run.returncode == 6
    if not (accepted or rejected):
        raise RuntimeError(f"{uplc.name}: unexpected evaluator result "
                           f"rc={run.returncode} {run.stdout} {run.stderr}")
    return accepted


def cases():
    filler = C.Constr(0, (C.b(b"x"),))
    yield ("lit-write", ws_source(
        '           MOVE 42 TO NUMS(1).\n'
        '           IF NUMS(1) NOT = EXPECTED REJECT BECAUSE "x" END-IF.\n'
        '           ACCEPT.'), filler, True)
    yield ("lit-write-bad", ws_source(
        '           MOVE 41 TO NUMS(1).\n'
        '           IF NUMS(1) NOT = EXPECTED REJECT BECAUSE "x" END-IF.\n'
        '           ACCEPT.'), filler, False)
    yield ("dyn-write", ws_source(
        '           MOVE 99 TO NUMS(WS-IDX).\n'
        '           IF NUMS(WS-IDX) NOT = 99 REJECT BECAUSE "x" END-IF.\n'
        '           ACCEPT.', "01 WS-IDX PIC 9(5) VALUE 2.\n"), filler, True)
    yield ("preserve-other", ws_source(
        '           MOVE 1 TO NUMS(1).\n           MOVE 2 TO NUMS(2).\n'
        '           MOVE 9 TO NUMS(1).\n'
        '           IF NUMS(2) NOT = 2 REJECT BECAUSE "x" END-IF.\n'
        '           IF NUMS(1) NOT = 9 REJECT BECAUSE "y" END-IF.\n'
        '           ACCEPT.'), filler, True)
    yield ("add-elem", ws_source(
        '           ADD 5 TO NUMS(2).\n'
        '           IF NUMS(2) NOT = 5 REJECT BECAUSE "x" END-IF.\n'
        '           IF NUMS(1) NOT = 0 REJECT BECAUSE "y" END-IF.\n'
        '           ACCEPT.'), filler, True)
    yield ("subtract-elem", ws_source(
        '           MOVE 7 TO NUMS(3).\n           SUBTRACT 2 FROM NUMS(3).\n'
        '           IF NUMS(3) NOT = 5 REJECT BECAUSE "x" END-IF.\n'
        '           ACCEPT.'), filler, True)
    yield ("oob-write-hi", ws_source(
        '           MOVE 9 TO NUMS(4).\n           ACCEPT.'), filler, False)
    yield ("oob-write-lo", ws_source(
        '           MOVE 9 TO NUMS(0).\n           ACCEPT.'), filler, False)
    yield ("oob-read", ws_source(
        '           IF NUMS(9) = 0 ACCEPT ELSE REJECT BECAUSE "x" END-IF.'),
        filler, False)

    def datum(vals, idx, exp):
        return C.Constr(0, (C.List(tuple(C.i(v) for v in vals)),
                            C.i(idx), C.i(exp)))
    vals = [10, 20, 30, 40, 50]
    yield ("linkage-read", LINKAGE_SRC, datum(vals, 2, 20), True)
    yield ("linkage-read-bad", LINKAGE_SRC, datum(vals, 2, 21), False)
    yield ("linkage-read-last", LINKAGE_SRC, datum(vals, 5, 50), True)
    yield ("linkage-read-oob", LINKAGE_SRC, datum(vals, 9, 20), False)


def check_shipped_contracts_lower(exe, directory):
    for name in ("array_assign_test", "array_assign_dynamic_test",
                 "array_test", "simple_array"):
        src = ROOT / "test/contracts" / (name + ".cabol")
        out = directory / (name + ".cir.uplc")
        run = subprocess.run(
            [exe, "compile", "-I", str(ROOT / "copybooks"),
             "--backend=cardano-ir", str(src), "-o", str(out)],
            capture_output=True, text=True, timeout=60)
        if run.returncode != 0 or not out.exists():
            raise RuntimeError(f"{name}: cardano-ir did not lower: "
                               f"{run.stderr} {run.stdout}")


def check_linkage_write_refused(exe, directory):
    # LINKAGE arrays are read-only: an element assignment must refuse
    # on the opt-in route rather than silently mutate the datum view.
    src_text = LINKAGE_SRC.replace(
        "           MOVE INDEX TO WS-INDEX.\n",
        "           MOVE 1 TO VALUES(1).\n           MOVE INDEX TO WS-INDEX.\n")
    run, _ = compile_backend(exe, "cardano-ir", src_text, directory, "linkwrite")
    if run.returncode == 0 or "CBL-CIR-FALLBACK" not in (run.stderr + run.stdout):
        raise RuntimeError("LINKAGE array write was not refused by cardano-ir")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--cabol", default=ROOT / "_build/default/src/cabol.exe")
    parser.add_argument("--pluc", default=None)
    add_legacy_argument(parser)
    args = parser.parse_args()
    exe = str(args.cabol)
    try:
        legacy = resolve_legacy_cli(args.legacy_cabol)
    except ValueError as e:
        raise SystemExit(f"FAIL {e}")
    if not Path(exe).exists():
        raise SystemExit(f"FAIL need cabol exe at {exe} (build src/cabol.exe)")
    pluc = args.pluc or shutil.which("pluc")
    if not pluc:
        raise SystemExit("FAIL need pinned pluc on PATH or --pluc")

    count = 0
    with tempfile.TemporaryDirectory() as tmp:
        directory = Path(tmp)
        check_shipped_contracts_lower(exe, directory)
        check_linkage_write_refused(exe, directory)
        count += 5
        for name, src_text, datum, expected in cases():
            a = arg(datum)
            for backend in ("legacy-cps", "cardano-ir"):
                run, out = compile_backend(exe_for_backend(exe, legacy, backend), backend, src_text, directory, name)
                if run.returncode != 0 or not out.exists():
                    raise RuntimeError(
                        f"{name} {backend}: compile failed: {run.stderr} {run.stdout}")
                got = evaluate(pluc, out, a)
                if got != expected:
                    raise RuntimeError(
                        f"{name} {backend}: expected accept={expected}, got {got}")
                count += 1
    print(f"PASS {count} cir-array checks")


if __name__ == "__main__":
    main()
