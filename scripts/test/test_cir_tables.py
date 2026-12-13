"""Fixed OCCURS group arrays (one array per child) on the opt-in
Cardano IR route.

A WORKING-STORAGE group item carrying OCCURS (e.g. CU-229's
``WS-STEP-ROW OCCURS 256 TIMES`` with PIC children) lowers to one
fixed list per leaf child, indexed 1-based exactly like a leaf
OCCURS array. Compiles generated cases with both backends and
evaluates them with the pinned evaluator: the cardano-ir route must
agree with legacy-cps on accept/reject, including out-of-range
indices (reject on both routes). Large tables use a folded list
update instead of a depth-unrolled one.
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

HEADER = """       IDENTIFICATION DIVISION.
       CONTRACT-ID. CIR-TABLES-TEST.
       AUTHOR. "CABOL-TEST-SUITE".
       DATE-WRITTEN. "2026-12-12".
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
{ws}
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 D-TRANSACTION.
          10 FILLER PIC X(1).
       05 D-REDEEMER.
          10 FILLER PIC X(1).
       05 SCRIPT-INFO.
          10 D-DATUM.
             15 FILLER PIC X(1).
       PROCEDURE DIVISION.
       MAIN-LOGIC.
{body}
       END CONTRACT CIR-TABLES-TEST.
"""

SMALL_WS = """       01 WS-TABLE.
          05 WS-ROW OCCURS 4 TIMES.
             10 WS-R-VAL PIC 9(5) VALUE 7.
             10 WS-R-TAG PIC X(1).
       01 WS-IDX PIC 9(5) VALUE 3.
       01 WS-SAVE PIC 9(5) VALUE 0.
       01 WS-SAVE-TAG PIC X(1)."""

NESTED_WS = """       01 WS-TABLE.
          05 WS-ROW OCCURS 4 TIMES.
             10 WS-SUB.
                15 WS-R-VAL PIC 9(5) VALUE 0.
             10 WS-R-TAG PIC X(1).
       01 WS-IDX PIC 9(5) VALUE 2."""


def source(ws, body):
    return HEADER.replace("{ws}", ws).replace("{body}", body)


def big_ws(n):
    return f"""       01 WS-TABLE.
          05 WS-ROW OCCURS {n} TIMES.
             10 WS-R-VAL PIC 9(5) VALUE 7.
             10 WS-R-TAG PIC X(1).
       01 WS-IDX PIC 9(5) VALUE {n}.
       01 WS-SAVE PIC 9(5) VALUE 0."""


def arg(datum):
    ctx = V.ctx(
        inputs=[V.txin(V.txout(V.addr_script(V.SCRIPT_HASH), 5000))],
        rng=C.interval_closed_from(1),
        redeemer=C.Constr(0, (C.b(b"x"),)),
        info=V.spending(datum))
    return C.render_arg(ctx)


def compile_backend(exe, backend, src_text, directory, tag, timeout=120):
    src = directory / (tag + ".cabol")
    out = directory / (tag + "." + backend + ".uplc")
    src.write_text(src_text)
    run = subprocess.run([exe, "compile", "-I", str(ROOT / "copybooks"),
                          "--backend=" + backend, str(src), "-o", str(out)],
                         capture_output=True, text=True, timeout=timeout)
    return run, out


def evaluate(pluc, uplc, a):
    run = subprocess.run([pluc, "--timeout", "60", str(uplc), "--arg", a],
                         text=True, capture_output=True, timeout=120)
    accepted = run.returncode == 0 and "(con unit ())" in run.stdout
    rejected = run.returncode == 6
    if not (accepted or rejected):
        raise RuntimeError(f"{uplc.name}: unexpected evaluator result "
                           f"rc={run.returncode} {run.stdout} {run.stderr}")
    return accepted


def cases():
    filler = C.Constr(0, (C.b(b"x"),))
    yield ("child-write-read", source(SMALL_WS,
        '           MOVE 42 TO WS-R-VAL(2).\n'
        '           IF WS-R-VAL(2) IS NOT EQUAL TO 42\n'
        '               REJECT BECAUSE "x" END-IF.\n'
        '           ACCEPT.'), filler, True)
    yield ("child-write-bad", source(SMALL_WS,
        '           MOVE 41 TO WS-R-VAL(2).\n'
        '           IF WS-R-VAL(2) IS NOT EQUAL TO 42\n'
        '               REJECT BECAUSE "x" END-IF.\n'
        '           ACCEPT.'), filler, False)
    yield ("child-initial-value", source(SMALL_WS,
        '           IF WS-R-VAL(3) IS NOT EQUAL TO 7\n'
        '               REJECT BECAUSE "x" END-IF.\n'
        '           ACCEPT.'), filler, True)
    yield ("other-row-untouched", source(SMALL_WS,
        '           MOVE 42 TO WS-R-VAL(2).\n'
        '           IF WS-R-VAL(1) IS NOT EQUAL TO 7\n'
        '               REJECT BECAUSE "x" END-IF.\n'
        '           IF WS-R-VAL(4) IS NOT EQUAL TO 7\n'
        '               REJECT BECAUSE "y" END-IF.\n'
        '           ACCEPT.'), filler, True)
    yield ("dyn-index", source(SMALL_WS,
        '           MOVE 99 TO WS-R-VAL(WS-IDX).\n'
        '           MOVE WS-R-VAL(WS-IDX) TO WS-SAVE.\n'
        '           IF WS-SAVE IS NOT EQUAL TO 99\n'
        '               REJECT BECAUSE "x" END-IF.\n'
        '           ACCEPT.'), filler, True)
    yield ("bytes-child", source(SMALL_WS,
        '           MOVE "A" TO WS-R-TAG(2).\n'
        '           MOVE WS-R-TAG(2) TO WS-SAVE-TAG.\n'
        '           IF WS-SAVE-TAG IS NOT EQUAL TO "A"\n'
        '               REJECT BECAUSE "x" END-IF.\n'
        '           ACCEPT.'), filler, True)
    yield ("add-elem", source(SMALL_WS,
        '           ADD 5 TO WS-R-VAL(2).\n'
        '           IF WS-R-VAL(2) IS NOT EQUAL TO 12\n'
        '               REJECT BECAUSE "x" END-IF.\n'
        '           ACCEPT.'), filler, True)
    yield ("oob-write-hi", source(SMALL_WS,
        '           MOVE 9 TO WS-R-VAL(5).\n'
        '           ACCEPT.'), filler, False)
    yield ("oob-write-lo", source(SMALL_WS,
        '           MOVE 9 TO WS-R-VAL(0).\n'
        '           ACCEPT.'), filler, False)
    yield ("oob-read", source(SMALL_WS,
        '           IF WS-R-VAL(9) IS EQUAL TO 7 ACCEPT\n'
        '           ELSE REJECT BECAUSE "x" END-IF.'), filler, False)
    yield ("nested-subgroup", source(NESTED_WS,
        '           MOVE 42 TO WS-R-VAL(WS-IDX).\n'
        '           IF WS-R-VAL(WS-IDX) IS NOT EQUAL TO 42\n'
        '               REJECT BECAUSE "x" END-IF.\n'
        '           ACCEPT.'), filler, True)
    yield ("big64-last-row", source(big_ws(64),
        '           MOVE 99 TO WS-R-VAL(WS-IDX).\n'
        '           MOVE WS-R-VAL(WS-IDX) TO WS-SAVE.\n'
        '           IF WS-SAVE IS NOT EQUAL TO 99\n'
        '               REJECT BECAUSE "x" END-IF.\n'
        '           IF WS-R-VAL(1) IS NOT EQUAL TO 7\n'
        '               REJECT BECAUSE "y" END-IF.\n'
        '           ACCEPT.'), filler, True)
    yield ("big64-first-row", source(big_ws(64),
        '           MOVE 99 TO WS-R-VAL(1).\n'
        '           IF WS-R-VAL(1) IS NOT EQUAL TO 99\n'
        '               REJECT BECAUSE "x" END-IF.\n'
        '           IF WS-R-VAL(64) IS NOT EQUAL TO 7\n'
        '               REJECT BECAUSE "y" END-IF.\n'
        '           ACCEPT.'), filler, True)


def check_big256(exe, pluc, directory):
    # Check initialization and preservation across a last-row write.
    src_text = source(big_ws(256),
        '           IF WS-R-VAL(256) IS NOT EQUAL TO 7\n'
        '               REJECT BECAUSE "initial" END-IF.\n'
        '           MOVE 99 TO WS-R-VAL(WS-IDX).\n'
        '           MOVE "A" TO WS-R-TAG(1).\n'
        '           IF WS-R-VAL(1) IS NOT EQUAL TO 7\n'
        '               REJECT BECAUSE "first" END-IF.\n'
        '           IF WS-R-TAG(1) IS NOT EQUAL TO "A"\n'
        '               REJECT BECAUSE "tag" END-IF.\n'
        '           IF WS-R-VAL(WS-IDX) IS NOT EQUAL TO 99\n'
        '               REJECT BECAUSE "x" END-IF.\n'
        '           ACCEPT.')
    run, out = compile_backend(exe, "cardano-ir", src_text, directory,
                               "big256", timeout=180)
    if run.returncode != 0 or not out.exists():
        raise RuntimeError("big256: cardano-ir compile failed: "
                           f"{run.stderr} {run.stdout}")
    if not evaluate(pluc, out, arg(C.Constr(0, (C.b(b"x"),)))):
        raise RuntimeError("big256: rejected initialized table or lost an update")
    return out.stat().st_size


def check_table_names_and_bounds(exe, pluc, directory):
    nested_occurs_ws = """       01 WS-TABLE.
          05 WS-ROW OCCURS 4 TIMES.
             10 WS-R-VAL PIC 9(5) OCCURS 3 TIMES."""
    run, _ = compile_backend(
        exe, "cardano-ir",
        source(nested_occurs_ws,
               '           ACCEPT.'),
        directory, "nested-occurs")
    if run.returncode == 0 or \
            "CBL-CIR-FALLBACK" not in (run.stderr + run.stdout):
        raise RuntimeError("nested OCCURS inside a group OCCURS was not "
                           "refused by cardano-ir")
    dup_ws = """       01 WS-TABLE.
          05 WS-ROW OCCURS 4 TIMES.
             10 WS-R-VAL PIC 9(5).
       01 WS-OTHER.
          05 WS-ROW2 OCCURS 2 TIMES.
             10 WS-R-VAL PIC 9(5)."""
    # CBL-77 permits homonyms in different records until a reference
    # is ambiguous. A duplicate in the same record is always invalid.
    run, out = compile_backend(
        exe, "cardano-ir", source(dup_ws, '           ACCEPT.'),
        directory, "distinct-groups")
    if run.returncode or not evaluate(pluc, out, arg(C.Constr(0, (C.b(b"x"),)))):
        raise RuntimeError(f"unused homonyms in distinct records: {run.stderr}")

    same_group = """       01 WS-TABLE.
          05 WS-ROW OCCURS 4 TIMES.
             10 WS-R-VAL PIC 9(5).
             10 WS-R-VAL PIC 9(5)."""
    for tag, ws, body, expected in (
        ("dup-child", same_group, "ACCEPT.",
         "[CBL-77] WS-R-VAL is declared twice in record WS-TABLE "
         "(WS-R-VAL OF WS-ROW OF WS-TABLE (WORKING-STORAGE, declared 2 times)); rename one"),
        ("ambiguous-child", dup_ws, "IF WS-R-VAL(1) = 0 ACCEPT ELSE REJECT END-IF.",
         "[CBL-77] WS-R-VAL is ambiguous (WS-R-VAL OF WS-ROW, WS-R-VAL OF WS-ROW2); qualify it"),
    ):
        run, _ = compile_backend(
            exe, "cardano-ir", source(ws, "           " + body), directory, tag)
        if run.returncode != 1 or expected not in run.stderr:
            raise RuntimeError(f"{tag}: expected {expected}, got {run.stderr}")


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
        check_table_names_and_bounds(exe, pluc, directory)
        count += 4
        size = check_big256(exe, pluc, directory)
        count += 1
        print(f"big256 cardano-ir uplc bytes: {size}")
        for name, src_text, datum, expected in cases():
            a = arg(datum)
            for backend in ("legacy-cps", "cardano-ir"):
                run, out = compile_backend(exe_for_backend(exe, legacy, backend), backend, src_text,
                                           directory, name)
                if run.returncode != 0 or not out.exists():
                    raise RuntimeError(
                        f"{name} {backend}: compile failed: "
                        f"{run.stderr} {run.stdout}")
                got = evaluate(pluc, out, a)
                if got != expected:
                    raise RuntimeError(
                        f"{name} {backend}: expected "
                        f"{'accept' if expected else 'reject'}, got "
                        f"{'accept' if got else 'reject'}")
            count += 1
    print(f"OK {count} cases")


if __name__ == "__main__":
    main()
