#!/usr/bin/env python3
"""Focused CIR regressions for ROUNDED COMPUTE / ADD / SUBTRACT,
including ON SIZE ERROR interaction.

Each case is a small self-contained CABOL program whose PROCEDURE
division ACCEPTs only when the rounded result (half away from zero,
signed negatives included, scaled receivers, exact intermediate
rounded once) matches the legacy-cps outcome. Programs are compiled
through the public CLI on BOTH the legacy-cps route and the
cardano-ir route, then both generated UPLC programs are executed
with the pinned pluc against a real corpus-battery ScriptContext
(CU-212 first battery row, rendered via
scripts/cost/contexts.render_arg exactly as the parity gate does).
A case passes only when both routes compile (no CBL-CIR-FALLBACK)
and both pluc verdicts agree with the expected accept/reject.

Run:
  timeout 600 python3 scripts/test/test_cir_round.py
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

PINNED_PLUC = (
    "/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc"
)

TEMPLATE = """IDENTIFICATION DIVISION.
CONTRACT-ID. CIR-ROUND-TEST.
SCRIPT-PURPOSE. SPENDING.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
COMPILER-TARGET. CARDANO-UPLC-V3.
DATA DIVISION.
WORKING-STORAGE SECTION.
{decls}
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 CONTRACT-TRANSACTION.
05 CONTRACT-REDEEMER.
05 SCRIPT-INFO.
10 CONTRACT-DATUM.
PROCEDURE DIVISION.
MAIN.
{body}
    ACCEPT.

END CONTRACT CIR-ROUND-TEST.
"""

# (name, decls, body, expect_accept). Bodies fall through to the
# footer ACCEPT only when the ROUNDED result matches; expect_accept
# False cases REJECT BECAUSE on the correct value.
CASES = [
    (
        "compute-half-up-int",
        "01 WS-R PIC 9(8) VALUE 0.",
        """    COMPUTE WS-R ROUNDED = 5 / 2
    IF WS-R NOT = 3 REJECT BECAUSE "HALF UP WRONG" END-IF.""",
        True,
    ),
    (
        "compute-half-wrong-value-rejects",
        "01 WS-R PIC 9(8) VALUE 0.",
        """    COMPUTE WS-R ROUNDED = 5 / 2
    IF WS-R = 2 REJECT BECAUSE "TRUNCATED NOT ROUNDED" END-IF
    IF WS-R NOT = 3 REJECT BECAUSE "HALF UP WRONG" END-IF.""",
        True,
    ),
    (
        "compute-neg-half-signed",
        "01 WS-R PIC S9(8) VALUE 0.",
        """    COMPUTE WS-R ROUNDED = -5 / 2
    IF WS-R NOT = -3 REJECT BECAUSE "NEG HALF WRONG" END-IF.""",
        True,
    ),
    (
        "compute-neg-half-unsigned-bare",
        # Legacy bare ROUNDED binder keeps the sign (no abs in round
        # mode); the unsigned receiver holds -3.
        "01 WS-R PIC 9(8) VALUE 0.",
        """    COMPUTE WS-R ROUNDED = -5 / 2
    IF WS-R NOT = -3 REJECT BECAUSE "NEG HALF WRONG" END-IF.""",
        True,
    ),
    (
        "compute-frac-half",
        "01 WS-R PIC 9(4)V99 VALUE 0.",
        """    COMPUTE WS-R ROUNDED = 469 / 200
    IF WS-R NOT = 2.35 REJECT BECAUSE "FRAC HALF WRONG" END-IF.""",
        True,
    ),
    (
        "compute-frac-down",
        "01 WS-R PIC 9(4)V99 VALUE 0.",
        """    COMPUTE WS-R ROUNDED = 468 / 200
    IF WS-R NOT = 2.34 REJECT BECAUSE "FRAC DOWN WRONG" END-IF.""",
        True,
    ),
    (
        "compute-literal-frac-half",
        "01 WS-R PIC 9(4)V99 VALUE 0.",
        """    COMPUTE WS-R ROUNDED = 2.345
    IF WS-R NOT = 2.35 REJECT BECAUSE "LITERAL HALF WRONG" END-IF.""",
        True,
    ),
    (
        "compute-exact-intermediate",
        # Exact intermediate rounded once: 7/2*2 is exactly 7, not
        # the per-operation truncation (7/2 -> 3) * 2 = 6.
        "01 WS-R PIC 9(8) VALUE 0.",
        """    COMPUTE WS-R ROUNDED = 7 / 2 * 2
    IF WS-R NOT = 7 REJECT BECAUSE "EXACT WRONG" END-IF.""",
        True,
    ),
    (
        "compute-unrounded-coreceiver",
        # An unrounded co-receiver of a ROUNDED statement truncates
        # the exact intermediate once (also 7), per legacy.
        "01 WS-R PIC 9(8) VALUE 0.\n01 WS-S PIC 9(8) VALUE 0.",
        """    COMPUTE WS-R ROUNDED WS-S = 7 / 2 * 2
    IF WS-R NOT = 7 REJECT BECAUSE "ROUNDED CO WRONG" END-IF
    IF WS-S NOT = 7 REJECT BECAUSE "UNROUNDED CO WRONG" END-IF.""",
        True,
    ),
    (
        "add-rounded-frac",
        "01 WS-A PIC 9(4)V99 VALUE 1.05.\n01 WS-R PIC 9(4)V9 VALUE 0.",
        """    ADD WS-A TO WS-R ROUNDED
    IF WS-R NOT = 1.1 REJECT BECAUSE "ADD FRAC WRONG" END-IF.""",
        True,
    ),
    (
        "add-rounded-int",
        "01 WS-R PIC 9(8) VALUE 2.",
        """    ADD 1.5 TO WS-R ROUNDED
    IF WS-R NOT = 4 REJECT BECAUSE "ADD INT WRONG" END-IF.""",
        True,
    ),
    (
        "add-rounded-neg-src",
        "01 WS-R PIC S9(8) VALUE 0.",
        """    ADD -2.5 TO WS-R ROUNDED
    IF WS-R NOT = -3 REJECT BECAUSE "ADD NEG WRONG" END-IF.""",
        True,
    ),
    (
        "subtract-rounded-neg-half",
        "01 WS-R PIC S9(8) VALUE 0.",
        """    SUBTRACT 2.5 FROM WS-R ROUNDED
    IF WS-R NOT = -3 REJECT BECAUSE "SUB NEG HALF WRONG" END-IF.""",
        True,
    ),
    (
        "compute-rounded-size-overflow",
        # 199/2 rounds to 100, which overflows PIC 9(2): ON body
        # runs and the receiver is preserved.
        "01 WS-R PIC 9(2) VALUE 0.\n01 WS-F PIC 9 VALUE 0.",
        """    COMPUTE WS-R ROUNDED = 199 / 2
        ON SIZE ERROR MOVE 1 TO WS-F
        NOT ON SIZE ERROR MOVE 2 TO WS-F
    END-COMPUTE
    IF WS-F NOT = 1 REJECT BECAUSE "SIZE OVF FLAG WRONG" END-IF
    IF WS-R NOT = 0 REJECT BECAUSE "SIZE OVF STORE WRONG" END-IF.""",
        True,
    ),
    (
        "compute-rounded-size-fit",
        # 197/2 rounds to 99, which fits PIC 9(2): NOT body runs.
        "01 WS-R PIC 9(2) VALUE 0.\n01 WS-F PIC 9 VALUE 0.",
        """    COMPUTE WS-R ROUNDED = 197 / 2
        ON SIZE ERROR MOVE 1 TO WS-F
        NOT ON SIZE ERROR MOVE 2 TO WS-F
    END-COMPUTE
    IF WS-F NOT = 2 REJECT BECAUSE "SIZE FIT FLAG WRONG" END-IF
    IF WS-R NOT = 99 REJECT BECAUSE "SIZE FIT STORE WRONG" END-IF.""",
        True,
    ),
    (
        "compute-rounded-notonly-overflow",
        # NOT-only overflow stores the rounded value truncated to
        # the receiver width (100 mod 100 = 0) and skips the body.
        "01 WS-R PIC 9(2) VALUE 0.\n01 WS-F PIC 9 VALUE 0.",
        """    COMPUTE WS-R ROUNDED = 199 / 2
        NOT ON SIZE ERROR MOVE 2 TO WS-F
    END-COMPUTE
    IF WS-F NOT = 0 REJECT BECAUSE "NOTONLY FLAG WRONG" END-IF
    IF WS-R NOT = 0 REJECT BECAUSE "NOTONLY STORE WRONG" END-IF.""",
        True,
    ),
    (
        "compute-rounded-size-frac-fit",
        # 99.99 fits PIC 9(2)V99 (scale-aware capacity).
        "01 WS-R PIC 9(2)V99 VALUE 0.\n01 WS-F PIC 9 VALUE 0.",
        """    COMPUTE WS-R ROUNDED = 9999 / 100
        ON SIZE ERROR MOVE 1 TO WS-F
        NOT ON SIZE ERROR MOVE 2 TO WS-F
    END-COMPUTE
    IF WS-F NOT = 2 REJECT BECAUSE "FRAC SIZE FIT FLAG WRONG" END-IF
    IF WS-R NOT = 99.99 REJECT BECAUSE "FRAC SIZE FIT STORE WRONG" END-IF.""",
        True,
    ),
    (
        "compute-rounded-size-frac-overflow",
        # 99.999 rounds to 100.00, overflowing PIC 9(2)V99.
        "01 WS-R PIC 9(2)V99 VALUE 0.\n01 WS-F PIC 9 VALUE 0.",
        """    COMPUTE WS-R ROUNDED = 99999 / 1000
        ON SIZE ERROR MOVE 1 TO WS-F
        NOT ON SIZE ERROR MOVE 2 TO WS-F
    END-COMPUTE
    IF WS-F NOT = 1 REJECT BECAUSE "FRAC SIZE OVF FLAG WRONG" END-IF
    IF WS-R NOT = 0 REJECT BECAUSE "FRAC SIZE OVF STORE WRONG" END-IF.""",
        True,
    ),
    (
        "add-rounded-size-overflow",
        # 99 + 0.5 rounds to 100, overflowing PIC 9(2).
        "01 WS-R PIC 9(2) VALUE 99.",
        """    ADD 0.5 TO WS-R ROUNDED
        ON SIZE ERROR MOVE 7 TO WS-R
    END-ADD
    IF WS-R NOT = 7 REJECT BECAUSE "ADD SIZE OVF WRONG" END-IF.""",
        True,
    ),
    (
        "subtract-rounded-size-fit",
        # 99 - 0.5 rounds to 99 (98.5 -> 99 half away), fits, NOT runs.
        "01 WS-R PIC 9(2) VALUE 99.\n01 WS-F PIC 9 VALUE 0.",
        """    SUBTRACT 0.5 FROM WS-R ROUNDED
        ON SIZE ERROR MOVE 1 TO WS-F
        NOT ON SIZE ERROR MOVE 2 TO WS-F
    END-SUBTRACT
    IF WS-F NOT = 2 REJECT BECAUSE "SUB SIZE FIT FLAG WRONG" END-IF
    IF WS-R NOT = 99 REJECT BECAUSE "SUB SIZE FIT STORE WRONG" END-IF.""",
        True,
    ),
    (
        "compute-rounded-trailing-p",
        # PIC 9(4)PP rounds to the nearest hundred: 123.45 -> 100.
        "01 WS-R PIC 9(4)PP VALUE 0.",
        """    COMPUTE WS-R ROUNDED = 12345 / 100
    IF WS-R NOT = 100 REJECT BECAUSE "TRAILING P WRONG" END-IF.""",
        True,
    ),
    (
        "compute-rounded-reject-case",
        # Correct value is 3; demanding 4 must REJECT on both routes.
        "01 WS-R PIC 9(8) VALUE 0.",
        """    COMPUTE WS-R ROUNDED = 5 / 2
    IF WS-R NOT = 4 REJECT BECAUSE "WRONG VALUE ACCEPTED PATH" END-IF.""",
        False,
    ),
]


def run(cmd, timeout):
    return subprocess.run(cmd, capture_output=True, text=True, timeout=timeout)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--cabol", default=str(REPO / "_build/default/src/cabol.exe"))
    ap.add_argument(
        "--pluc",
        default=PINNED_PLUC
        if pathlib.Path(PINNED_PLUC).exists()
        else (shutil.which("pluc") or "pluc"),
    )
    ap.add_argument("--legacy-cabol")
    args = ap.parse_args()
    from test_cabol_cir_parity import resolve_legacy_cli
    legacy = resolve_legacy_cli(args.legacy_cabol)

    import cabol_corpus_batteries as B  # noqa: E402
    import contexts as C  # noqa: E402

    ctx_arg = C.render_arg(B.BATTERIES["CU-212-pebble-two-party-escrow"][0]["ctx"])
    cabol = pathlib.Path(args.cabol)
    if not cabol.exists():
        print(f"FAIL cabol binary missing: {cabol}")
        return 1

    failures = 0
    with tempfile.TemporaryDirectory(prefix="cir-round-") as td:
        work = pathlib.Path(td)
        for name, decls, body, expect_accept in CASES:
            src = work / f"{name}.cabol"
            src.write_text(TEMPLATE.format(decls=decls, body=body))
            verdicts = {}
            for backend in ("legacy-cps", "cardano-ir"):
                uplc = work / f"{name}.{backend}.uplc"
                try:
                    comp = run(
                        [legacy if backend == "legacy-cps" else str(cabol), "compile", f"--backend={backend}",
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
