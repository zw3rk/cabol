#!/usr/bin/env python3
"""Focused regressions for CIR early-exit lowering (ACCEPT / GOBACK).

Legacy CPS semantics (src/cps/transform.ml): ACCEPT and GOBACK both
lower to THalt -- a successful halt of the whole validator wherever
they execute, including inside a PERFORMed paragraph (the caller
continuation never runs). These probes compile each program through
the public CLI on BOTH routes (legacy-cps and cardano-ir), execute
with the pinned pluc, and require identical verdicts.

Run: python3 scripts/test/test_cir_exits.py [--cabol PATH]
"""

from __future__ import annotations

import argparse
import subprocess
import sys
import tempfile
from pathlib import Path

REPO = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(REPO / "scripts/test"))
from test_cabol_cir_parity import add_legacy_argument, resolve_legacy_cli  # noqa: E402

HEADER = """       IDENTIFICATION DIVISION.
       CONTRACT-ID. CIR-EXITS-TEST.
       AUTHOR. "CABOL-TEST-SUITE".
       DATE-WRITTEN. "2026-12-12".
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WS-X  PIC S9(18) USAGE COMP-5 VALUE 0.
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
"""

CTX = (
    "(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, "
    "Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], "
    "Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], "
    "Map [], Map [], Constr 0 [B #00], Map [], List [], Constr 1 [], "
    "I 0], Constr 0 [B #00], Constr 1 [Constr 0 [B #00, I 0], "
    "Constr 0 [Constr 0 []]]]))"
)

# (name, body, expected verdict on both routes)
PROBES = [
    (
        "accept-if-then",
        """       MAIN.
           IF WS-X = 0
              ACCEPT
           END-IF.
           REJECT BECAUSE "after if".
""",
        "ACCEPT",
    ),
    (
        "accept-if-else",
        """       MAIN.
           IF WS-X = 1
              MOVE 2 TO WS-X
           ELSE
              ACCEPT
           END-IF.
           REJECT BECAUSE "after if".
""",
        "ACCEPT",
    ),
    (
        "accept-both-branches",
        """       MAIN.
           IF WS-X = 0
              ACCEPT
           ELSE
              REJECT BECAUSE "else rejects"
           END-IF.
""",
        "ACCEPT",
    ),
    (
        "accept-after-reject-unreachable",
        """       MAIN.
           REJECT BECAUSE "first".
           ACCEPT.
""",
        "REJECT",
    ),
    (
        "goback-top-mid-sequence",
        """       MAIN.
           GOBACK.
           REJECT BECAUSE "unreachable".
""",
        "ACCEPT",
    ),
    (
        "accept-in-performed",
        """       MAIN.
           PERFORM P.
           REJECT BECAUSE "caller after".
       P.
           ACCEPT.
""",
        "ACCEPT",
    ),
    (
        "goback-in-performed",
        """       MAIN.
           PERFORM P.
           REJECT BECAUSE "caller after".
       P.
           GOBACK.
""",
        "ACCEPT",
    ),
    (
        "accept-in-performed-branch",
        """       MAIN.
           PERFORM P.
           REJECT BECAUSE "caller after".
       P.
           IF WS-X = 0
              ACCEPT
           END-IF.
           REJECT BECAUSE "para after if".
""",
        "ACCEPT",
    ),
    (
        "accept-evaluate-arm",
        """       MAIN.
           EVALUATE WS-X
              WHEN 0
                 ACCEPT
              WHEN OTHER
                 REJECT BECAUSE "other"
           END-EVALUATE.
""",
        "ACCEPT",
    ),
    (
        "accept-evaluate-arm-fall-other",
        """       MAIN.
           EVALUATE WS-X
              WHEN 0
                 ACCEPT
              WHEN 1
                 MOVE 2 TO WS-X
              WHEN OTHER
                 MOVE 3 TO WS-X
           END-EVALUATE.
           IF WS-X = 2
              ACCEPT
           END-IF.
           REJECT BECAUSE "fell through".
""",
        "ACCEPT",
    ),
    (
        "reject-preserved",
        """       MAIN.
           IF WS-X = 0
              REJECT BECAUSE "zero"
           END-IF.
           ACCEPT.
""",
        "REJECT",
    ),
]


def verdict(cli: str, route: str, src: Path, work: Path, name: str) -> str:
    uplc = work / f"{name}.{route}.uplc"
    cmd = [cli, "compile", f"--backend={route}", str(src), "-o", str(uplc)]
    r = subprocess.run(cmd, capture_output=True, text=True, timeout=180)
    if r.returncode != 0 or not uplc.exists():
        return f"COMPILE-FAIL({route}): {r.stderr.strip()[:300]}"
    r2 = subprocess.run(
        ["pluc", str(uplc), "--arg", CTX], capture_output=True, text=True, timeout=60
    )
    if r2.returncode == 0:
        return "ACCEPT"
    if r2.returncode == 6:
        return "REJECT"
    return f"EVALUATOR(rc={r2.returncode}): {(r2.stdout + r2.stderr)[:200]}"


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument(
        "--cabol",
        default=str(REPO / "_build/default/src/cabol.exe"),
        help="public CLI (default: _build/default/src/cabol.exe)",
    )
    add_legacy_argument(ap)
    args = ap.parse_args()
    try:
        legacy_cli = resolve_legacy_cli(args.legacy_cabol)
    except ValueError as e:
        print(f"FAIL {e}")
        return 1
    cli = args.cabol
    if not Path(cli).exists():
        alt = REPO / "src/cabol.exe"
        if alt.exists():
            cli = str(alt)
        else:
            print(f"FAIL cabol binary not found: {cli} (build it first)")
            return 1

    with tempfile.TemporaryDirectory(prefix="cir-exits-") as tmp:
        work = Path(tmp)
        failures = 0
        for name, body, expected in PROBES:
            src = work / f"{name}.cabol"
            src.write_text(HEADER + body + "       END CONTRACT CIR-EXITS-TEST.\n")
            legacy = verdict(legacy_cli, "legacy-cps", src, work, name)
            cir = verdict(cli, "cardano-ir", src, work, name)
            ok = legacy == expected and cir == expected
            status = "ok" if ok else "FAIL"
            if not ok:
                failures += 1
            print(f"{status} {name}: legacy={legacy} cir={cir} expected={expected}")
    print(f"{len(PROBES) - failures}/{len(PROBES)} probes passed")
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
