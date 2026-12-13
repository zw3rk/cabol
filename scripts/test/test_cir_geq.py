"""CALL "value-geq" parity: legacy-CPS vs --backend=cardano-ir (CU-139).

Semantics under test are the legacy ones (src/cps/transform_v3_helpers.ml
value_geq_lookup): 1 iff every (policy, token, qty) entry of the datum
Value is covered by the sum over outputs paid to the payee pubkey
(lovelace rides the (empty, empty) key; absent assets read 0), else 0.
A non-Map expecting/inner value or a non-integer quantity faults
(fail-closed), but the walk short-circuits: entries after the first
failing one are never inspected, so a malformed entry there does not
fault and the result is a clean 0.

Each case runs through the real CLI on both backends (-O1/-O3) and the
pinned pluc; the verdict category (accept / clean reject / fault) must
match the legacy expectation on both backends.
"""
import argparse
import shutil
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

I, B, Constr, Map = C.i, C.b, C.Constr, C.Map
PAYEE = b"P" * 28
OTHER = b"Q" * 28
POL = b"P" * 28
POL2 = b"R" * 28
TOK = b"NFT"

SOURCE = """       IDENTIFICATION DIVISION.
       CONTRACT-ID. GEQ-MIN-TEST.
       AUTHOR. "CABOL-TEST-SUITE".
       DATE-WRITTEN. "2026-12-12".
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WS-PAYEE        USAGE DATA.
       01 WS-EXPECT       USAGE DATA MAP-OF DATA TO DATA.
       01 WS-OK           PIC S9(18) USAGE COMP-5 VALUE 0.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
          02 TX-INFO           USAGE DATA TAG 0.
             03 FILLER         USAGE DATA.
             03 FILLER         USAGE DATA.
             03 FILLER         USAGE DATA.
             03 FILLER         USAGE DATA.
             03 FILLER         USAGE DATA.
             03 FILLER         USAGE DATA.
             03 FILLER         USAGE DATA.
             03 FILLER         USAGE DATA.
             03 FILLER         USAGE DATA.
             03 FILLER         USAGE DATA.
             03 FILLER         USAGE DATA.
             03 FILLER         USAGE DATA.
             03 FILLER         USAGE DATA.
             03 FILLER         USAGE DATA.
             03 FILLER         USAGE DATA.
             03 FILLER         USAGE DATA.
          02 REDEEMER          USAGE DATA.
          02 SPENDING-INFO     USAGE DATA TAG SPENDING.
             03 SPENDING-REF   USAGE DATA TAG 0.
                04 TX-ID       PIC X(32) USAGE BYTE-STRING.
                04 TX-INDEX    USAGE INTEGER.
             03 ESCROW-DATUM   USAGE DATA OPTIONAL.
       PROCEDURE DIVISION USING SCRIPT-CONTEXT.
       MAIN.
           CALL "data-constr-field-data" USING ESCROW-DATUM 0
               RETURNING WS-PAYEE
           CALL "data-constr-field-data" USING ESCROW-DATUM 1
               RETURNING WS-EXPECT
           CALL "value-geq" USING WS-PAYEE WS-EXPECT RETURNING WS-OK
           IF WS-OK = 1 ACCEPT ELSE REJECT BECAUSE "geq" END-IF.

       END CONTRACT GEQ-MIN-TEST.
"""


def valmap(*entries):
    return Map(tuple(
        (B(p), Map(tuple((B(t), I(q)) for t, q in toks)))
        for p, toks in entries))


def out(pkh, lovelace=0, assets=()):
    return V.txout(V.addr_pkh(pkh), lovelace, list(assets))


def arg(expecting, outputs, payee_data=None):
    datum = Constr(0, (B(PAYEE) if payee_data is None else payee_data,
                       expecting))
    info = C.spending_script_info(V.SCRIPT_HASH, 0, datum)
    ctx = V.ctx(
        inputs=[V.txin(V.txout(V.addr_script(V.SCRIPT_HASH), 5000))],
        outputs=outputs,
        rng=C.interval_closed_from(1),
        redeemer=Constr(0, ()),
        info=info)
    return C.render_arg(ctx)


def cases():
    # (name, expecting Data, outputs, expected category)
    yield ("exact", valmap((POL, ((TOK, 2),))),
           [out(PAYEE, 1000, [(POL, TOK, 2)])], "accept")
    yield ("short", valmap((POL, ((TOK, 3),))),
           [out(PAYEE, 1000, [(POL, TOK, 2)])], "reject")
    yield ("split", valmap((POL, ((TOK, 2),))),
           [out(PAYEE, 0, [(POL, TOK, 1)]), out(PAYEE, 0, [(POL, TOK, 1)])],
           "accept")
    yield ("other-pkh", valmap((POL, ((TOK, 2),))),
           [out(OTHER, 0, [(POL, TOK, 2)])], "reject")
    yield ("lovelace-ok", valmap((b"", ((b"", 5000),))),
           [out(PAYEE, 5000)], "accept")
    yield ("lovelace-short", valmap((b"", ((b"", 5001),))),
           [out(PAYEE, 5000)], "reject")
    yield ("empty", Map(()), [], "accept")
    yield ("zero-qty-absent", valmap((POL, ((TOK, 0),))), [], "accept")
    yield ("negative-qty", valmap((POL, ((TOK, -1),))), [], "accept")
    yield ("multi-ok",
           valmap((POL, ((TOK, 1),)), (POL2, ((b"AAA", 2),))),
           [out(PAYEE, 0, [(POL, TOK, 1), (POL2, b"AAA", 2)])], "accept")
    yield ("multi-one-short",
           valmap((POL, ((TOK, 1),)), (POL2, ((b"AAA", 3),))),
           [out(PAYEE, 0, [(POL, TOK, 1), (POL2, b"AAA", 2)])], "reject")
    yield ("malformed-outer", I(5), [out(PAYEE, 1000)], "fault")
    yield ("malformed-inner", Map(((B(POL), I(5)),)),
           [out(PAYEE, 1000)], "fault")
    yield ("malformed-qty",
           Map(((B(POL), Map(((B(TOK), B(b"x")),))),)),
           [out(PAYEE, 0, [(POL, TOK, 9)])], "fault")
    yield ("pass-then-malformed-inner",
           Map(((B(POL), Map(((B(TOK), I(1)),))), (B(POL2), I(5)))),
           [out(PAYEE, 0, [(POL, TOK, 1)])], "fault")
    yield ("sc-outer-fail-then-badinner",
           Map(((B(POL), Map(((B(TOK), I(10)),))), (B(POL2), I(5)))),
           [out(PAYEE, 0)], "reject")
    yield ("sc-inner-fail-then-badqty",
           Map(((B(POL), Map(((B(b"AAA"), I(10)), (B(TOK), B(b"x"))))),)),
           [out(PAYEE, 0)], "reject")
    # Non-bytes keys never match an output asset (absent reads 0), so a
    # zero quantity passes and a positive one cleanly rejects.
    yield ("nonbytes-policy-qty0",
           Map(((I(5), Map(((B(TOK), I(0)),))),)),
           [out(PAYEE, 1000, [(POL, TOK, 5)])], "accept")
    yield ("nonbytes-policy-qty1",
           Map(((I(5), Map(((B(TOK), I(1)),))),)),
           [out(PAYEE, 1000, [(POL, TOK, 5)])], "reject")
    yield ("nonbytes-token-qty0",
           Map(((B(POL), Map(((I(7), I(0)),))),)),
           [out(PAYEE, 1000, [(POL, TOK, 5)])], "accept")


def payee_cases():
    # (name, payee Data, expecting Data, outputs, expected category)
    # A non-bytes payee never matches an output credential (paid sums
    # to 0), so a zero quantity passes and a positive one rejects.
    yield ("nonbytes-payee-qty0", I(5), valmap((POL, ((TOK, 0),))),
           [out(PAYEE, 1000, [(POL, TOK, 5)])], "accept")
    yield ("nonbytes-payee-qty1", I(5), valmap((POL, ((TOK, 1),))),
           [out(PAYEE, 1000, [(POL, TOK, 5)])], "reject")


def category(run):
    text = run.stdout + run.stderr
    if run.returncode == 0 and "(con unit ())" in run.stdout:
        return "accept"
    if run.returncode == 6 and "Encountered error term" in text:
        return "reject"
    return "fault"


def check(cli, legacy, pluc, directory):
    src = directory / "geq.cabol"
    src.write_text(SOURCE)
    case_list = [(name, arg(exp, outs), want) for name, exp, outs, want in cases()]
    case_list += [(name, arg(exp, outs, payee), want)
                  for name, payee, exp, outs, want in payee_cases()]
    count = 0
    for backend in ("legacy-cps", "cardano-ir"):
        for level in ("-O1", "-O3"):
            out = directory / f"geq-{backend}{level}.uplc"
            subprocess.run([exe_for_backend(cli, legacy, backend), "compile", "--backend=" + backend, level,
                            src, "-o", out],
                           check=True, timeout=120, capture_output=True)
            for name, rendered, want in case_list:
                run = subprocess.run([pluc, "--timeout", "20", out,
                                      "--arg", rendered],
                                     text=True, capture_output=True, timeout=60)
                got = category(run)
                if got != want:
                    raise RuntimeError(
                        f"{out.name} case {name}: expected {want}, got {got} "
                        f"(rc={run.returncode}) {run.stdout} {run.stderr}")
                count += 1
    print(f"PASS {count} value-geq runtime checks")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--cabol", default=ROOT / "_build/default/src/cabol.exe")
    parser.add_argument("--pluc", default=shutil.which("pluc") or "pluc")
    add_legacy_argument(parser)
    args = parser.parse_args()
    with tempfile.TemporaryDirectory() as tmp:
        check(str(args.cabol), resolve_legacy_cli(args.legacy_cabol), args.pluc, Path(tmp))
