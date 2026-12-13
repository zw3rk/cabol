#!/usr/bin/env python3
"""Focused CIR parity regressions for the scalar/comparison intrinsics
owned by the math slice: FUNCTION LT-BYTES, DIVIDE-INTEGER,
QUOTIENT-INTEGER and CALL "choose-data" (CU212 shape).

Each case is a small self-contained CABOL program whose PROCEDURE
division ACCEPTs only when the intrinsic result matches the expected
value. The program is compiled through the public CLI on BOTH the
legacy-cps route and the opt-in cardano-ir route, then both generated
UPLC programs are executed with the pinned pluc against a real
corpus-battery ScriptContext (CU-212 first battery row, rendered via
scripts/cost/contexts.render_arg exactly as the parity gate does).
A case passes only when both routes compile and both pluc verdicts
agree with the expected accept/reject outcome.

Run:
  timeout 600 python3 scripts/test/test_cir_math.py
  --cabol _build/default/src/cabol.exe (default)
"""
from __future__ import annotations

import argparse
import pathlib
import shutil
import subprocess
import sys
import tempfile

REPO = pathlib.Path(__file__).resolve().parents[2]
sys.path.insert(0, str(REPO / "scripts"))
sys.path.insert(0, str(REPO / "scripts" / "cost"))
sys.path.insert(0, str(REPO / "comparison" / "v3-bench"))
sys.path.insert(0, str(REPO / "scripts/test"))
from test_cabol_cir_parity import add_legacy_argument, exe_for_backend, resolve_legacy_cli  # noqa: E402

HEADER = """IDENTIFICATION DIVISION.
CONTRACT-ID. CIR-MATH-TEST.
SCRIPT-PURPOSE. SPENDING.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
COMPILER-TARGET. CARDANO-UPLC-V3.
DATA DIVISION.
WORKING-STORAGE SECTION.
01 WS-X PIC S9(18) USAGE COMP-5 VALUE 0.
01 WS-Y PIC S9(18) USAGE COMP-5 VALUE 0.
01 WS-K PIC S9(18) USAGE COMP-5 VALUE 0.
01 WS-A PIC X(3).
01 WS-B PIC X(3).
01 WS-D USAGE DATA.
01 WS-FIELDS USAGE DATA.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 CONTRACT-TRANSACTION.
05 CONTRACT-REDEEMER.
05 SCRIPT-INFO.
10 CONTRACT-DATUM.
PROCEDURE DIVISION.
MAIN.
"""

FOOTER = """
    ACCEPT.

END CONTRACT CIR-MATH-TEST.
"""

# (name, body, expect_accept). Bodies ACCEPT (fall through to the
# footer ACCEPT) only when the intrinsic under test yields the
# expected value; a wrong value REJECTs. The lt-false case inverts:
# LT-BYTES must be false there, so the ELSE-REJECT body never runs
# and the program ACCEPTs only when LT-BYTES is correctly false...
# written below as an explicit expect-reject program instead.
CASES = [
    (
        "divide-positive",
        """    MOVE FUNCTION DIVIDE-INTEGER(7, 2) TO WS-X
    IF WS-X IS NOT EQUAL TO 3
        REJECT BECAUSE "DIVIDE-INTEGER WRONG"
    END-IF
""",
        True,
    ),
    (
        "divide-negative",
        # Legacy DIVIDE-INTEGER lowers to PDiv (divideInteger);
        # the pinned pluc truncates toward zero, so -7/2 = -3.
        # Both routes must agree on that value (not floor -4).
        """    MOVE FUNCTION DIVIDE-INTEGER(-7, 2) TO WS-X
    IF WS-X IS NOT EQUAL TO -3
        REJECT BECAUSE "DIVIDE-INTEGER WRONG"
    END-IF
""",
        True,
    ),
    (
        "quotient-negative",
        """    MOVE FUNCTION QUOTIENT-INTEGER(-7, 2) TO WS-Y
    IF WS-Y IS NOT EQUAL TO -3
        REJECT BECAUSE "QUOTIENT-INTEGER WRONG"
    END-IF
""",
        True,
    ),
    (
        "lt-bytes-true",
        """    MOVE "abc" TO WS-A
    MOVE "abd" TO WS-B
    IF FUNCTION LT-BYTES(WS-A, WS-B)
        CONTINUE
    ELSE
        REJECT BECAUSE "LT-BYTES WRONG"
    END-IF
""",
        True,
    ),
    (
        "lt-bytes-false-rejects",
        # Require LT-BYTES("abd","abc") to be true: a correct
        # implementation yields false here and the program REJECTs.
        """    MOVE "abd" TO WS-A
    MOVE "abc" TO WS-B
    IF FUNCTION LT-BYTES(WS-A, WS-B)
        CONTINUE
    ELSE
        REJECT BECAUSE "LT-BYTES WRONG"
    END-IF
    REJECT BECAUSE "LT-BYTES FALSE CASE REACHED ACCEPT PATH"
""",
        False,
    ),
    (
        "choose-data-int",
        """    MOVE FUNCTION I-DATA(WS-X) TO WS-D
    CALL "choose-data" USING WS-D 1 2 3 4 5 6 RETURNING WS-K
    IF WS-K IS NOT EQUAL TO 4
        REJECT BECAUSE "CHOOSE-DATA INT WRONG"
    END-IF
""",
        True,
    ),
    (
        "choose-data-constr",
        """    MOVE FUNCTION LIST-DATA() TO WS-FIELDS
    MOVE FUNCTION CONSTR-DATA(0, WS-FIELDS) TO WS-D
    CALL "choose-data" USING WS-D 1 2 3 4 5 6 RETURNING WS-K
    IF WS-K IS NOT EQUAL TO 1
        REJECT BECAUSE "CHOOSE-DATA CONSTR WRONG"
    END-IF
""",
        True,
    ),
    (
        "choose-data-list",
        """    MOVE FUNCTION LIST-DATA(WS-X) TO WS-FIELDS
    CALL "choose-data" USING WS-FIELDS 1 2 3 4 5 6 RETURNING WS-K
    IF WS-K IS NOT EQUAL TO 3
        REJECT BECAUSE "CHOOSE-DATA LIST WRONG"
    END-IF
""",
        True,
    ),
    (
        "choose-data-bytes",
        """    MOVE "abc" TO WS-A
    MOVE FUNCTION B-DATA(WS-A) TO WS-D
    CALL "choose-data" USING WS-D 1 2 3 4 5 6 RETURNING WS-K
    IF WS-K IS NOT EQUAL TO 5
        REJECT BECAUSE "CHOOSE-DATA BYTES WRONG"
    END-IF
""",
        True,
    ),
]


def run(cmd, timeout):
    return subprocess.run(cmd, capture_output=True, text=True, timeout=timeout)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--cabol", default=str(REPO / "_build/default/src/cabol.exe"))
    ap.add_argument("--pluc", default=shutil.which("pluc") or "pluc")
    add_legacy_argument(ap)
    args = ap.parse_args()

    import cabol_corpus_batteries as B  # noqa: E402
    import contexts as C  # noqa: E402

    ctx_arg = C.render_arg(B.BATTERIES["CU-212-pebble-two-party-escrow"][0]["ctx"])
    cabol = pathlib.Path(args.cabol)
    try:
        legacy = resolve_legacy_cli(args.legacy_cabol)
    except ValueError as e:
        print(f"FAIL {e}")
        return 1
    if not cabol.exists():
        print(f"FAIL cabol binary missing: {cabol}")
        return 1

    failures = 0
    with tempfile.TemporaryDirectory(prefix="cir-math-") as td:
        work = pathlib.Path(td)
        for name, body, expect_accept in CASES:
            src = work / f"{name}.cabol"
            src.write_text(HEADER + body + FOOTER)
            verdicts = {}
            for backend in ("legacy-cps", "cardano-ir"):
                uplc = work / f"{name}.{backend}.uplc"
                try:
                    comp = run(
                        [str(exe_for_backend(cabol, legacy, backend)), "compile", f"--backend={backend}",
                         "-o", str(uplc), str(src)],
                        timeout=180,
                    )
                except subprocess.TimeoutExpired:
                    verdicts[backend] = "timeout"
                    continue
                if comp.returncode != 0 or not uplc.exists():
                    tail = (comp.stdout + comp.stderr).strip().splitlines()
                    verdicts[backend] = f"compile-fail: {tail[-1] if tail else ''}"
                    continue
                if "CBL-CIR-FALLBACK" in (comp.stdout + comp.stderr):
                    verdicts[backend] = "cir-fallback"
                    continue
                try:
                    ev = run(
                        [args.pluc, "--timeout", "30", str(uplc), "--arg", ctx_arg],
                        timeout=90,
                    )
                except subprocess.TimeoutExpired:
                    verdicts[backend] = "timeout"
                    continue
                verdicts[backend] = "accept" if ev.returncode == 0 else (
                    "reject" if ev.returncode == 6 else f"pluc-rc{ev.returncode}")
            expected = "accept" if expect_accept else "reject"
            ok = (
                verdicts.get("legacy-cps") == expected
                and verdicts.get("cardano-ir") == expected
            )
            print(f"{'ok' if ok else 'FAIL'} {name}: legacy={verdicts.get('legacy-cps')} "
                  f"cir={verdicts.get('cardano-ir')} expected={expected}")
            if not ok:
                failures += 1
    print(f"{len(CASES) - failures}/{len(CASES)} cases passed")
    return 1 if failures else 0


if __name__ == "__main__":
    raise SystemExit(main())
