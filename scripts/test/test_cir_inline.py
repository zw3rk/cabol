#!/usr/bin/env python3
"""Runtime parity for CALL read-*-datum-field-* on the opt-in CIR route.

Compiles synthetic programs through the public CLI on BOTH backends
(legacy-cps and cardano-ir), executes the generated UPLC with pluc on
synthetic ScriptContexts, and requires every verdict to match the
legacy semantics: first element at the script hash in ledger order,
inline datum required, literal field index, field kind enforced.

Run: python3 scripts/test/test_cir_inline.py [--cabol EXE] [--pluc EXE]
"""
import argparse
import os
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "comparison/v3-bench"))
sys.path.insert(0, str(ROOT / "scripts"))
import vectors as V  # noqa: E402
from cost import contexts as C  # noqa: E402
sys.path.insert(0, str(ROOT / "scripts/test"))
from test_cabol_cir_parity import add_legacy_argument, exe_for_backend, resolve_legacy_cli  # noqa: E402

PARTNER = b"\xab" * 28
OTHER = b"\xcd" * 28

TEMPLATE = """       IDENTIFICATION DIVISION.
       CONTRACT-ID. CIR-INLINE-TEST.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       ON-CHAIN-IO SECTION.
       REFERENCE-SCRIPT-CONTROL.
           SELECT PARTNER-SCRIPT ASSIGN TO
               SCRIPT-HASH
               "{hash_hex}".
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       77 WS-INT PIC S9(18) USAGE COMP-5 VALUE 0.
       77 WS-BYTES PIC X(8).
       77 WS-DATA USAGE DATA.
       77 WS-TAG PIC S9(18) USAGE COMP-5 VALUE 0.
       77 WS-CHILD PIC S9(18) USAGE COMP-5 VALUE 0.
       77 WS-IDX PIC S9(18) USAGE COMP-5 VALUE 0.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TEST-TRANSACTION.
          10 FILLER PIC X(1).
       05 TEST-REDEEMER.
          10 FILLER PIC X(1).
       05 SCRIPT-INFO.
          10 FILLER USAGE DATA.
       PROCEDURE DIVISION.
       MAIN.
{body}
           ACCEPT.
       END CONTRACT CIR-INLINE-TEST.
"""

CALL = {
    "input": "read-input-datum-field-{}",
    "reference-input": "read-reference-input-datum-field-{}",
    "output": "read-output-datum-field-{}",
}

INNER = C.Constr(3, (C.i(42), C.b(b"12345678"), C.Constr(7, (C.i(9),))))


def txout_datum(addr, datum_constr):
    return C.Constr(0, (addr, V.value(5000), datum_constr, C.nothing()))


def elem(family, datum_constr, addr=None):
    out = txout_datum(addr or V.addr_script(PARTNER), datum_constr)
    return V.txin(out) if family in ("input", "reference-input") else out


def inline(inner):
    return C.Constr(2, (inner,))


NO_DATUM = C.Constr(0, ())
DATUM_HASH = C.Constr(1, (C.b(b"h" * 32),))


def render(family, elems):
    tx = C.tx_info(
        inputs=elems if family == "input" else (),
        reference_inputs=elems if family == "reference-input" else (),
        outputs=elems if family == "output" else (),
        validity=V.interval(V.closed(V.NEG), V.closed(V.POS)),
        tx_id=V.TXID,
    )
    ctx = C.script_context(tx, C.Constr(0, ()), V.spending(C.Constr(0, ())))
    return C.render_arg(ctx)


def cases():
    """(name, body, [(arg, accept)]) plus compile-refusal bodies."""
    wrong_kind = C.Constr(3, (C.b(b"notanint"), C.b(b"12345678"),
                              C.Constr(7, (C.i(9),))))
    wrong_int = C.Constr(3, (C.i(99), C.b(b"12345678"),
                             C.Constr(7, (C.i(9),))))
    for family, call in CALL.items():
        other_elem = elem(family, inline(INNER), addr=V.addr_script(OTHER))
        key_elem = elem(family, inline(INNER))
        pkh_elem = elem(family, inline(INNER), addr=V.addr_pkh(b"P" * 28))
        body_int = f"""           CALL "{call.format('int')}"
              USING PARTNER-SCRIPT 0
              RETURNING WS-INT.
           IF WS-INT IS NOT EQUAL TO 42
              REJECT BECAUSE "int field"
           END-IF."""
        yield f"{family}-int", body_int, [
            (render(family, [key_elem]), True),
            (render(family, [other_elem, key_elem]), True),
            (render(family, [pkh_elem, key_elem]), True),
            (render(family, []), False),
            (render(family, [other_elem]), False),
            (render(family, [elem(family, NO_DATUM)]), False),
            (render(family, [elem(family, DATUM_HASH)]), False),
            (render(family, [elem(family, inline(wrong_kind))]), False),
            # First match wins: later matches are never re-read.
            (render(family, [key_elem, elem(family, inline(wrong_int))]), True),
            (render(family, [elem(family, inline(wrong_int)), key_elem]), False),
            (render(family, [key_elem, elem(family, NO_DATUM)]), True),
        ]
        body_bytes = f"""           CALL "{call.format('bytes')}"
              USING PARTNER-SCRIPT 1
              RETURNING WS-BYTES.
           IF WS-BYTES IS NOT EQUAL TO "12345678"
              REJECT BECAUSE "bytes field"
           END-IF."""
        yield f"{family}-bytes", body_bytes, [
            (render(family, [key_elem]), True),
            (render(family, []), False),
            (render(family, [elem(family, inline(wrong_int))]), True),
            (render(family, [elem(family, inline(
                C.Constr(3, (C.i(42), C.i(7), C.Constr(7, (C.i(9),))))))]), False),
        ]
        body_data = f"""           CALL "{call.format('data')}"
              USING PARTNER-SCRIPT 2
              RETURNING WS-DATA.
           CALL "data-constr-tag"
              USING WS-DATA
              RETURNING WS-TAG.
           IF WS-TAG IS NOT EQUAL TO 7
              REJECT BECAUSE "data field tag"
           END-IF.
           CALL "data-constr-field-int"
              USING WS-DATA 0
              RETURNING WS-CHILD.
           IF WS-CHILD IS NOT EQUAL TO 9
              REJECT BECAUSE "data field child"
           END-IF."""
        yield f"{family}-data", body_data, [
            (render(family, [key_elem]), True),
            (render(family, [elem(family, NO_DATUM)]), False),
            (render(family, [elem(family, inline(
                C.Constr(3, (C.i(42), C.b(b"12345678"), C.i(5)))))]), False),
        ]

    # Out-of-range literal field index rejects (output family).
    yield "output-int-oob", """           CALL "read-output-datum-field-int"
              USING PARTNER-SCRIPT 5
              RETURNING WS-INT.
           IF WS-INT IS NOT EQUAL TO 42
              REJECT BECAUSE "int field"
           END-IF.""", [
        (render("output", [elem("output", inline(INNER))]), False),
    ]

    # Whole inline datum (read-output-datum).
    yield "output-datum", """           CALL "read-output-datum"
              USING PARTNER-SCRIPT
              RETURNING WS-DATA.
           CALL "data-constr-tag"
              USING WS-DATA
              RETURNING WS-TAG.
           IF WS-TAG IS NOT EQUAL TO 3
              REJECT BECAUSE "datum tag"
           END-IF.""", [
        (render("output", [elem("output", inline(INNER))]), True),
        (render("output", []), False),
        (render("output", [elem("output", NO_DATUM)]), False),
    ]


REFUSAL_BODIES = {
    "nonliteral-index": """           CALL "read-output-datum-field-int"
              USING PARTNER-SCRIPT WS-IDX
              RETURNING WS-INT.""",
}


def compile_one(cli, backend, level, src, out):
    return subprocess.run(
        [str(cli), "compile", "--backend=" + backend, level, str(src),
         "-o", str(out)],
        text=True, capture_output=True, timeout=120)


def check(cli, legacy, pluc, directory):
    count = 0
    text = TEMPLATE.format(hash_hex=(b"\xab" * 28).hex(), body="{body}")
    for name, body, contexts in cases():
        src = directory / (name + ".cabol")
        src.write_text(text.replace("{body}", body))
        for backend in ("legacy-cps", "cardano-ir"):
            for level in ("-O1", "-O3"):
                out = directory / f"{name}-{backend}{level}.uplc"
                r = compile_one(exe_for_backend(cli, legacy, backend), backend, level, src, out)
                if r.returncode != 0:
                    raise RuntimeError(
                        f"{out.name} compile failed: {r.stderr.strip()[:400]}")
                for index, (arg, accept) in enumerate(contexts):
                    run = subprocess.run(
                        [pluc, "--timeout", "20", str(out), "--arg", arg],
                        text=True, capture_output=True, timeout=60)
                    if (run.returncode != (0 if accept else 6)
                            or (accept and "(con unit ())" not in run.stdout)):
                        raise RuntimeError(
                            f"{out.name} case {index} expected accept={accept}, "
                            f"got {run.returncode} {run.stdout} {run.stderr}")
                    count += 1
    for name, body in REFUSAL_BODIES.items():
        src = directory / (name + ".cabol")
        src.write_text(text.replace("{body}", body))
        for backend in ("legacy-cps", "cardano-ir"):
            out = directory / f"{name}-{backend}.uplc"
            r = compile_one(exe_for_backend(cli, legacy, backend), backend, "-O1", src, out)
            if r.returncode == 0:
                raise RuntimeError(f"{name} {backend} compiled, expected refusal")
            count += 1
    print(f"PASS {count} inline datum-field checks")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--cabol", default=ROOT / "_build/default/src/cabol.exe")
    parser.add_argument("--pluc", default=os.environ.get("CABOL_PLUC", "pluc"))
    add_legacy_argument(parser)
    args = parser.parse_args()
    with tempfile.TemporaryDirectory() as tmp:
        check(args.cabol, resolve_legacy_cli(args.legacy_cabol), args.pluc, Path(tmp))
