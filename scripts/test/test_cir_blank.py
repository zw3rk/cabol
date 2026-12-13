#!/usr/bin/env python3
"""Bare (unnamed) 88-level condition-name regressions for cardano-ir.

A bare condition (`EVALUATE TRUE WHEN <cond>`, `IF <cond>`, `IF NOT
<cond>`) carries no field name in the AST (`CondIdentifier (cond, "")`);
the owning field must be resolved from the 88 declarations, whether
that field lives in WORKING-STORAGE or in LINKAGE (redeemer/datum).
These cases compile through the public CLI on BOTH legacy-cps and
cardano-ir and run under the pinned pluc against spending contexts
with crafted datum/redeemer values, so accept and reject verdicts
must agree on both routes. Ambiguous and unknown bare conditions
must stay compile-time refusals on both routes.

All seven affected contracts must compile on both routes.

Run:
  timeout 600 python3 scripts/test/test_cir_blank.py
  --cabol _build/default/src/cabol.exe (default)
"""
from __future__ import annotations

import argparse
import pathlib
import subprocess
import sys
import tempfile


from test_cabol_cir_parity import (add_legacy_argument, classify_eval,
                                 exe_for_backend, resolve_cli,
                                 resolve_legacy_cli, resolve_pluc)

REPO = pathlib.Path(__file__).resolve().parents[2]
sys.path.insert(0, str(REPO / "comparison" / "v3-bench"))
sys.path.insert(0, str(REPO / "scripts"))
import vectors as V  # noqa: E402
from cost import contexts as C  # noqa: E402

HEADER = """       IDENTIFICATION DIVISION.
       CONTRACT-ID. CIR-BLANK-TEST.
       AUTHOR. "CABOL-TEST-SUITE".
       DATE-WRITTEN. "2026-12-13".
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WS-GROUP.
          05 WS-FLAG PIC 9(1) VALUE {ws_flag}.
             88 WS-ON VALUE 1.
             88 WS-OFF VALUE 0.
       01 WS-X PIC S9(18) USAGE COMP-5 VALUE 0.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 B-TRANSACTION.
           10 FILLER PIC X(1).
       05 B-REDEEMER.
           10 B-ACTION PIC 9(1).
              88 B-GO VALUE 0.
              88 B-STOP VALUE 1.
       05 SCRIPT-INFO.
           10 B-DATUM.
              15 B-STATE PIC 9(1).
                 88 B-READY VALUE 0.
                 88 B-DONE VALUE 1.
              15 B-AMOUNT PIC S9(18) USAGE COMP-5.
       PROCEDURE DIVISION.
       MAIN-PARA.
           EVALUATE TRUE
              WHEN B-GO PERFORM DO-GO
              WHEN OTHER REJECT BECAUSE "unknown action"
           END-EVALUATE.
           ACCEPT.
       DO-GO.
           IF NOT B-READY
              REJECT BECAUSE "not ready"
           END-IF.
           IF WS-ON
              CONTINUE
           ELSE
              REJECT BECAUSE "ws off"
           END-IF.
           MOVE B-AMOUNT TO WS-X.
           IF WS-X IS NOT EQUAL TO 42
              REJECT BECAUSE "amount"
           END-IF.
       END CONTRACT CIR-BLANK-TEST.
"""

# (name, ws_flag_value, datum_state, datum_amount, redeemer_action, expect_accept)
CASES = [
    ("go-ready-amount42", 1, 0, 42, 0, True),
    ("stop-action-rejects", 1, 0, 42, 1, False),
    ("done-state-rejects", 1, 1, 42, 0, False),
    ("wrong-amount-rejects", 1, 0, 43, 0, False),
    ("ws-off-rejects", 0, 0, 42, 0, False),
]

CORPUS = [
    "amm_demo",
    "amm_stage2",
    "marketplace_listing",
    "marketplace_listing_cip68",
    "order_listing",
    "proposal_validator",
    "proposal_validator_weighted",
]

AMBIGUOUS = HEADER.format(ws_flag=1).replace(
    "       01 WS-X PIC S9(18) USAGE COMP-5 VALUE 0.",
    "       01 WS-X PIC S9(18) USAGE COMP-5 VALUE 0.\n"
    "       01 WS-OTHER PIC 9(1) VALUE 1.\n"
    "          88 WS-ON VALUE 1.",
)

UNKNOWN = HEADER.format(ws_flag=1).replace("IF WS-ON", "IF WS-MISSING")


def run(cmd, timeout=180):
    return subprocess.run(cmd, capture_output=True, text=True, timeout=timeout)


def argument(datum, redeemer):
    info = C.spending_script_info(b"a" * 32, 0, datum)
    ctx = V.ctx(
        inputs=[V.txin(V.txout(V.addr_script(V.SCRIPT_HASH), 5000))],
        rng=C.interval_closed_from(1),
        redeemer=redeemer,
        info=info,
    )
    return C.render_arg(ctx)


def compile_one(cabol, backend, src, out, extra=()):
    comp = run(
        [str(cabol), "compile", f"--backend={backend}", "-O1",
         "-I", str(REPO / "copybooks"), *extra, str(src), "-o", str(out)]
    )
    text = comp.stdout + comp.stderr
    if comp.returncode != 0 or not out.exists() or "CBL-CIR-FALLBACK" in text:
        return None, text
    return out, text


def pluc_verdict(pluc, uplc, arg):
    ev = run([pluc, "--timeout", "30", str(uplc), "--arg", arg], timeout=90)
    return classify_eval(ev.returncode, ev.stdout).lower()


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--cabol")
    ap.add_argument("--pluc")
    add_legacy_argument(ap)
    args = ap.parse_args()
    pluc = resolve_pluc(args.pluc)
    cabol = resolve_cli(args.cabol)
    try:
        legacy = resolve_legacy_cli(args.legacy_cabol)
    except ValueError as e:
        print(f"FAIL {e}")
        return 1
    if not cabol or not pluc:
        print(f"FAIL cabol={cabol} pluc={pluc}")
        return 1

    failures = 0

    def check(name, ok, detail=""):
        nonlocal failures
        print(f"{'ok' if ok else 'FAIL'} {name} {detail}")
        if not ok:
            failures += 1

    with tempfile.TemporaryDirectory(prefix="cir-blank-") as td:
        work = pathlib.Path(td)
        # Runtime parity on synthetic bare-condition programs.
        for flag in (0, 1):
            src = work / f"ws{flag}.cabol"
            src.write_text(HEADER.format(ws_flag=flag))
            compiled = {}
            for backend in ("legacy-cps", "cardano-ir"):
                out, _ = compile_one(
                    exe_for_backend(cabol, legacy, backend), backend, src, work / f"ws{flag}.{backend}.uplc")
                compiled[backend] = out
            for (name, cflag, state, amount, action, expect_accept) in CASES:
                if cflag != flag:
                    continue
                expected = "accept" if expect_accept else "reject"
                arg = argument(
                    C.Constr(0, (C.i(state), C.i(amount))),
                    C.Constr(0, (C.i(action),)))
                verdicts = {
                    b: (pluc_verdict(pluc, p, arg) if p else "compile-fail")
                    for b, p in compiled.items()
                }
                check(name, verdicts == {"legacy-cps": expected,
                                         "cardano-ir": expected},
                      f"legacy={verdicts['legacy-cps']} "
                      f"cir={verdicts['cardano-ir']} expected={expected}")

        # Ambiguous and unknown bare conditions refuse on both routes.
        for name, text in (("ambiguous-bare", AMBIGUOUS),
                           ("unknown-bare", UNKNOWN)):
            src = work / f"{name}.cabol"
            src.write_text(text)
            for backend in ("legacy-cps", "cardano-ir"):
                out, comp_text = compile_one(
                    exe_for_backend(cabol, legacy, backend), backend, src, work / f"{name}.{backend}.uplc")
                needle = ("[CBL-77] WS-ON is ambiguous" if name.startswith("amb")
                          else "unknown condition-name")
                ok = out is None and (backend == "legacy-cps" or needle in comp_text)
                check(f"{name}-{backend}-refused", ok)

        for name in CORPUS:
            src = REPO / "test" / "contracts" / f"{name}.cabol"
            legacy_out, _ = compile_one(
                exe_for_backend(cabol, legacy, "legacy-cps"), "legacy-cps", src, work / f"{name}.legacy.uplc")
            cir, _ = compile_one(
                cabol, "cardano-ir", src, work / f"{name}.cir.uplc")
            ok = legacy_out is not None and cir is not None
            check(f"corpus-{name}", ok,
                  f"legacy={'ok' if legacy_out else 'fail'} "
                  f"cir={'ok' if cir else 'fallback'}")

    print(f"failures={failures}")
    return 1 if failures else 0


if __name__ == "__main__":
    raise SystemExit(main())
