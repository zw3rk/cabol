"""Compare interval arithmetic and loop state using the public CLI and V3 evaluator."""
import argparse
from pathlib import Path
import subprocess
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "comparison/v3-bench"))
sys.path.insert(0, str(ROOT / "scripts"))
import vectors as V
from cost import contexts as C
sys.path.insert(0, str(ROOT / "scripts/test"))
from test_cabol_cir_parity import add_legacy_argument, exe_for_backend, resolve_legacy_cli  # noqa: E402


def argument(lo, hi, mint=None):
    ctx = V.ctx(inputs=[V.txin(V.txout(V.addr_script(V.SCRIPT_HASH), 5000))],
                rng=V.interval(lo, hi), mint=mint, redeemer=C.Constr(0, ()),
                info=V.spending(C.Constr(0, ())))
    return C.render_arg(ctx)


def cases():
    lo = C.bound(C.finite(10), True)
    hi = C.bound(C.finite(20), True)
    neg = C.bound(V.NEG, True)
    pos = C.bound(V.POS, True)
    malformed = C.Constr(0, (C.finite(20), C.Constr(2, ())))
    for side, expr, ctxs in [
        ("start", "FUNCTION TX-VALID-FROM() = 10", [
            (lo, pos, True), (C.bound(C.finite(9), False), pos, True),
            (C.bound(C.finite(10), False), hi, False), (neg, hi, False)]),
        ("end", "FUNCTION TX-VALID-TO() = 20", [
            (neg, hi, True), (neg, C.bound(C.finite(21), False), True),
            (lo, C.bound(C.finite(20), False), False), (lo, pos, False),
            (lo, malformed, False)])]:
        yield side, f'IF {expr} ACCEPT ELSE REJECT BECAUSE "value" END-IF.', ctxs
    yield "after", """MOVE 19 TO WS-SUM.
           VALIDATE VALIDITY-RANGE END IS AFTER WS-SUM.
           ACCEPT.""", [(lo, hi, True), (lo, C.bound(C.finite(20), False), False),
                        (lo, pos, False), (lo, malformed, False)]


def sources(template):
    prefix = template.split("       MAIN.")[0]
    for name, body, contexts in cases():
        yield name, prefix, body, [(argument(lo, hi), ok) for lo, hi, ok in contexts]

    # Absence is an observable value. A present but ill-shaped datum
    # must still fail before the policy can take its "present" branch.
    optional = prefix.split("       05 SCRIPT-INFO.")[0] + """       05 SCRIPT-INFO USAGE DATA TAG SPENDING.
           10 FILLER USAGE DATA.
           10 D-DATUM USAGE DATA TAG 0 OPTIONAL.
       PROCEDURE DIVISION.
"""
    for condition in ("IS OMITTED", "IS NOT OMITTED"):
        checks = []
        for datum in (None, C.Constr(0, ()), C.Constr(1, ()), C.i(3)):
            info = C.spending_script_info(b"a" * 32, 0, datum)
            ctx = V.ctx(inputs=[V.txin(V.txout(V.addr_script(V.SCRIPT_HASH), 5000))],
                        rng=C.interval_closed_from(1), redeemer=C.Constr(0, ()), info=info)
            ok = datum is None if condition == "IS OMITTED" else datum == C.Constr(0, ())
            checks.append((C.render_arg(ctx), ok))
        body = f'IF D-DATUM {condition} ACCEPT ELSE REJECT BECAUSE "presence" END-IF.'
        yield condition.replace(" ", "-"), optional, body, checks

    raw = optional.replace("DATA TAG 0 OPTIONAL", "DATA OPTIONAL")
    body = """CALL "data-constr-field-int" USING D-DATUM OF SCRIPT-INFO 0
               RETURNING WS-SUM
           IF WS-SUM = 42 ACCEPT ELSE REJECT BECAUSE "value" END-IF."""
    checks = []
    for datum in (None, C.i(42), C.i(43)):
        info = C.spending_script_info(b"a" * 32, 0, datum)
        ctx = V.ctx(inputs=[V.txin(V.txout(V.addr_script(V.SCRIPT_HASH), 5000))],
                    rng=C.interval_closed_from(1), redeemer=C.Constr(0, ()), info=info)
        checks.append((C.render_arg(ctx), datum == C.i(42)))
    yield "optional-cell", raw, body, checks
    bare = body.replace('"data-constr-field-int" USING D-DATUM OF SCRIPT-INFO 0',
                        '"data-as-integer" USING D-DATUM')
    yield "optional-payload", raw, bare, checks

    body = """EVALUATE MATCHING D-DATUM
               WHEN CONSTR 3 (WS-SUM)
                   IF WS-SUM = 42 ACCEPT ELSE REJECT BECAUSE "value" END-IF
               WHEN OTHER REJECT BECAUSE "tag"
           END-EVALUATE."""
    checks = []
    for tag, n in ((3, 42), (0, 42), (3, 43)):
        info = C.spending_script_info(b"a" * 32, 0, C.Constr(tag, (C.i(n),)))
        ctx = V.ctx(inputs=[V.txin(V.txout(V.addr_script(V.SCRIPT_HASH), 5000))],
                    rng=C.interval_closed_from(1), redeemer=C.Constr(0, ()), info=info)
        checks.append((C.render_arg(ctx), tag == 3 and n == 42))
    yield "match-optional-payload", raw, body, checks

    # A leading absence rejection dominates both PERFORM calls. A
    # qualified read still sees the Maybe cell, a bare read its payload.
    body = """IF D-DATUM IS OMITTED REJECT BECAUSE "missing" END-IF
           PERFORM READ-CELL
           IF WS-SUM NOT = 42 REJECT BECAUSE "cell" END-IF
           PERFORM READ-PAYLOAD
           IF WS-SUM = 42 ACCEPT ELSE REJECT BECAUSE "payload" END-IF.
       READ-CELL.
           CALL "data-constr-field-int" USING D-DATUM OF SCRIPT-INFO 0
               RETURNING WS-SUM.
       READ-PAYLOAD.
           CALL "data-as-integer" USING D-DATUM RETURNING WS-SUM."""
    yield "guarded-payload", raw, body, [
        (C.render_arg(V.ctx(inputs=[], rng=C.interval_closed_from(1),
                            redeemer=C.Constr(0, ()),
                            info=C.spending_script_info(b"a" * 32, 0, datum))),
         datum == C.i(42))
        for datum in (None, C.i(42), C.i(41), C.b(b"x"))]

    # An output lookup requires a canonical Value. Run the exact same
    # pairs through the mint helper too, which retains first-match rules.
    assets = prefix.replace("       LINKAGE SECTION.", """       01 WS-EMPTY PIC X(1) VALUE x"".
       LINKAGE SECTION.""")
    body = """CALL "value-of-nth-output-asset"
               USING WS-IDX WS-EMPTY WS-EMPTY RETURNING WS-SUM
           IF WS-SUM = 7 ACCEPT ELSE REJECT BECAUSE "quantity" END-IF."""
    key = C.b(b"")
    good = C.Map(((key, C.i(7)),))
    checks = []
    mint_checks = []
    bad_currency = "currency symbol must be a byte string"
    bad_token = "token name must be a byte string"
    currency_order = "non-canonical (currency keys not strictly ascending)"
    token_order = "non-canonical (token keys not strictly ascending)"
    for pairs, ok, error in [
            ([(key, good)], True, None),
            ([(C.i(0), C.i(1)), (key, good)], True, bad_currency),
            ([(key, C.Map(((C.i(0), C.i(9)), (key, C.i(7)))))], True, bad_token),
            ([(key, good), (key, C.i(0))], True, currency_order),
            ([(key, C.i(0)), (key, good)], False, "inner value must be a Map"),
            ([(key, C.Map(((key, C.i(8)), (key, C.i(7)))))], False, token_order),
            ([(C.i(0), good)], False, bad_currency),
            ([(key, good), (C.b(b"z"), C.Map(()))], True,
             "non-canonical (empty inner map)"),
            ([(key, C.Map(((key, C.i(7)), (C.b(b"x"), C.i(0)))))], True,
             "non-canonical (zero quantity)"),
            ([(key, C.Map(((C.b(b"x"), C.i(9)), (key, C.i(7)))))], True,
             token_order)]:
        out = C.Constr(0, (V.addr_script(V.SCRIPT_HASH), C.Map(tuple(pairs)),
                           C.Constr(0, ()), C.nothing()))
        ctx = V.ctx(inputs=[], outputs=[out], rng=C.interval_closed_from(1),
                    redeemer=C.Constr(0, ()), info=V.spending(C.Constr(0, ())))
        checks.append((C.render_arg(ctx), ok, error))
        mint = V.ctx(inputs=[], outputs=[], rng=C.interval_closed_from(1),
                     mint=C.Map(tuple(pairs)), redeemer=C.Constr(0, ()),
                     info=V.spending(C.Constr(0, ())))
        mint_checks.append((C.render_arg(mint), ok))
    yield "value-byte-keys", assets, body, checks
    yield "mint-byte-keys", assets, body.replace(
        '"value-of-nth-output-asset"', '"value-of-mint-asset"').replace(
        'USING WS-IDX WS-EMPTY', 'USING WS-EMPTY'), mint_checks

    # Each map entry must see the previous iteration's WS-SUM.
    mint_prefix = prefix.replace("       LINKAGE SECTION.", """       01 WS-POL USAGE DATA.
       01 WS-AMT USAGE DATA.
       LINKAGE SECTION.""").replace("           10 FILLER PIC X(1).",
        "           10 FILLER USAGE DATA.\n" * 4 +
        "           10 MINT-VALUE USAGE DATA MAP-OF DATA TO DATA.", 1)
    body = """PERFORM VARYING WS-POL, WS-AMT IN MINT-VALUE
               ADD 1 TO WS-SUM
           END-PERFORM.
           IF WS-SUM = 2 ACCEPT ELSE REJECT BECAUSE "count" END-IF."""
    inputs = []
    for n in (0, 1, 2, 3):
        tokens = C.Map(((C.b(b"xx"), C.i(1)),))
        mint = C.Map(tuple((C.b(bytes([i]) * 28), tokens) for i in range(n)))
        inputs.append((argument(C.bound(C.finite(1), True),
                                C.bound(V.POS, True), mint), n == 2))
    yield "map", mint_prefix, body, inputs

    typed = mint_prefix.replace("       LINKAGE SECTION.", """       01 WS-MAP USAGE DATA MAP-OF BYTESTRING TO DATA.
       01 WS-COINS USAGE DATA MAP-OF BYTESTRING TO INTEGER.
       01 WS-KEY PIC X(28).
       01 WS-TOKEN PIC X(32).
       LINKAGE SECTION.""")
    body = """MOVE MINT-VALUE TO WS-MAP
           PERFORM VARYING WS-KEY, WS-COINS IN WS-MAP
               PERFORM VARYING WS-TOKEN, WS-IDX IN WS-COINS
                   ADD WS-IDX TO WS-SUM
               END-PERFORM
           END-PERFORM
           IF WS-SUM = 2 AND WS-IDX = 0
               ACCEPT ELSE REJECT BECAUSE "sum" END-IF."""
    yield "nested-map", typed, body, inputs

    info = prefix.split("       05 SCRIPT-INFO.")[0] + """       05 SCRIPT-INFO USAGE DATA.
       PROCEDURE DIVISION.
"""
    body = """CALL "data-constr-tag" USING SCRIPT-INFO RETURNING WS-SUM
           IF WS-SUM = 1 ACCEPT ELSE REJECT BECAUSE "purpose" END-IF."""
    yield "script-info", info, body, [(inputs[0][0], True)]

    seq = prefix.replace("       05 D-REDEEMER.\n           10 FILLER PIC X(1).",
                         "       05 D-REDEEMER USAGE DATA.")
    body = """IF FUNCTION NULL-LIST(FUNCTION TAIL-LIST(D-REDEEMER))
               ACCEPT ELSE REJECT BECAUSE "singleton" END-IF."""
    checks = []
    for n in (0, 1, 2):
        ctx = V.ctx(inputs=[V.txin(V.txout(V.addr_script(V.SCRIPT_HASH), 5000))],
                    rng=C.interval_closed_from(1), redeemer=C.List(tuple(C.i(i) for i in range(n))),
                    info=V.spending(C.Constr(0, ())))
        checks.append((C.render_arg(ctx), n == 1))
    yield "singleton", seq, body, checks

    for start, final, total in [(1, 3, 3), (7, 7, 0)]:
        body = f"""PERFORM VARYING WS-IDX FROM {start} BY 1
               UNTIL WS-IDX > 5 OR WS-SUM = 3
               IF WS-IDX > 2 REJECT BECAUSE "late" END-IF
               ADD WS-IDX TO WS-SUM
           END-PERFORM
           IF WS-SUM = {total} AND WS-IDX = {final}
               ACCEPT ELSE REJECT BECAUSE "exit" END-IF."""
        yield f"until-or-{start}", prefix, body, [(inputs[0][0], True)]

    body = """PERFORM VARYING WS-IDX FROM 1 BY 1 UNTIL WS-IDX > 6
               ADD WS-IDX TO WS-SUM
               IF WS-IDX = 2
                   ADD 1 TO WS-SUM
                   EXIT PERFORM
               END-IF
               IF WS-IDX > 1 REJECT BECAUSE "late" END-IF
           END-PERFORM
           IF WS-IDX = 2 AND WS-SUM = 4
               ACCEPT ELSE REJECT BECAUSE "exit index" END-IF."""
    yield "exit-varying", prefix, body, [(inputs[0][0], True)]

    body = """PERFORM VARYING WS-IDX FROM 1 BY 1 UNTIL WS-IDX > 3
               PERFORM UNTIL WS-SUM > 10
                   ADD 1 TO WS-SUM
                   EXIT PERFORM
                   REJECT BECAUSE "late"
               END-PERFORM
           END-PERFORM
           IF WS-IDX = 4 AND WS-SUM = 3
               ACCEPT ELSE REJECT BECAUSE "nested exit" END-IF."""
    yield "exit-nested", prefix, body, [(inputs[0][0], True)]

    signers = prefix.replace("       LINKAGE SECTION.", """       01 WS-SIGNER PIC X(28) VALUE "aaaaaaaaaaaaaaaaaaaaaaaaaaaa".
       01 WS-SKIP PIC X(28) VALUE "bbbbbbbbbbbbbbbbbbbbbbbbbbbb".
       LINKAGE SECTION.""")
    checks = []
    for sigs in ([], [b"b" * 28], [b"a" * 28], [b"b" * 28, b"a" * 28]):
        ctx = V.ctx(inputs=[V.txin(V.txout(V.addr_script(V.SCRIPT_HASH), 5000))],
                    rng=C.interval_closed_from(1), sigs=sigs,
                    redeemer=C.Constr(0, ()), info=V.spending(C.Constr(0, ())))
        checks.append((C.render_arg(ctx), b"a" * 28 in sigs))
    for kind, count in [
        ("call", 'CALL "count-signatures-in" USING 1 WS-SIGNER 0 WS-SKIP RETURNING WS-SUM'),
        ("function", 'COMPUTE WS-SUM = FUNCTION COUNT-SIGNATURES-IN(1, WS-SIGNER, 0, WS-SKIP)'),
    ]:
        body = count + """
           IF WS-SUM = 1 ACCEPT ELSE REJECT BECAUSE "count" END-IF."""
        yield "signatures-" + kind, signers, body, checks

    # The inner paragraph must return its write through the wrapper, even
    # though the only reader is a later call in the outer paragraph.
    body = """PERFORM WRAPPER.
           PERFORM CHECK-SUM.
           ACCEPT.
       WRAPPER.
           PERFORM SET-SUM.
       SET-SUM.
           MOVE 7 TO WS-SUM.
       CHECK-SUM.
           IF WS-SUM = 7 REJECT BECAUSE "seven" END-IF."""
    yield "nested", prefix, body, [(inputs[0][0], False)]

    # A branch must keep a write needed through a later paragraph, even
    # when no direct read follows. A dead result must still run the call.
    for n in (0, 1):
        body = f"""MOVE {n} TO WS-IDX.
           EVALUATE WS-IDX
               WHEN 0 PERFORM SET-SUM
               WHEN OTHER MOVE 9 TO WS-SUM
           END-EVALUATE.
           PERFORM CHECK-SUM.
           ACCEPT.
       SET-SUM.
           MOVE 7 TO WS-SUM.
       CHECK-SUM.
           IF WS-SUM = 7 REJECT BECAUSE "seven" END-IF."""
        yield f"branch-{n}", prefix, body, [(inputs[0][0], n == 1)]
    body = """EVALUATE WS-IDX
               WHEN 0 PERFORM CHECK-SUM
               WHEN OTHER MOVE 3 TO WS-SUM
           END-EVALUATE.
           ACCEPT.
       CHECK-SUM.
           IF WS-SUM = 0 REJECT BECAUSE "zero" END-IF."""
    yield "dead-result", prefix, body, [(inputs[0][0], False)]


def check_infinity(cli, directory):
    """A1 uses the upper bound. Its declared lower bound must still decode."""
    src = ROOT / "comparison/v3-bench/contracts/cabol/auction.cabol"
    tx, redeemer, info = V.auction_vectors()[0].ctx.fields
    count = 0
    for level in ("-O1", "-O3"):
        out = directory / f"infinity{level}.uplc"
        subprocess.run([cli, "compile", level, src, "-o", out], check=True, timeout=30)
        for tag in (0, 2):
            for fields in ((), (C.i(23),)):
                lower = C.bound(C.Constr(tag, fields), True)
                interval = V.interval(lower, tx.fields[7].fields[1])
                changed = C.Constr(tx.tag, (*tx.fields[:7], interval, *tx.fields[8:]))
                arg = C.render_arg(C.Constr(0, (changed, redeemer, info)))
                run = subprocess.run(["pluc", "--timeout", "20", out, "--arg", arg],
                                     text=True, capture_output=True, timeout=30)
                if (run.returncode != (6 if fields else 0) or
                        (not fields and "(con unit ())" not in run.stdout)):
                    raise RuntimeError(f"{level} infinity {tag} fields={fields}: {run}")
                count += 1
    return count


def check(cli, legacy, directory):
    template = (ROOT / "test/contracts/perform_post_loop_test.cabol").read_text()
    count = 0
    for name, prefix, body, contexts in sources(template):
        src = directory / (name + ".cabol")
        src.write_text(prefix + "       MAIN.\n           " + body +
                       "\n       END CONTRACT PERFORM-POST-LOOP-TEST.\n")
        for backend in ("legacy-cps", "cardano-ir"):
            for level in ("-O1", "-O3"):
                out = directory / f"{name}-{backend}{level}.uplc"
                subprocess.run([exe_for_backend(cli, legacy, backend), "compile", "--backend=" + backend, level,
                                src, "-o", out], check=True, timeout=30)
                for index, (arg, accept, *native_error) in enumerate(contexts):
                    error = native_error[0] if native_error and backend == "cardano-ir" else None
                    if error:
                        accept = False
                    run = subprocess.run(["pluc", "--timeout", "20", out, "--arg",
                                          arg], text=True,
                                         capture_output=True, timeout=30)
                    if error and (run.stdout + run.stderr).strip() != (
                            "Evaluation error: unValueData: " + error):
                        raise RuntimeError(f"{out.name} case {index} expected {error}, "
                                           f"got {run.stdout} {run.stderr}")
                    if (run.returncode != (0 if accept else 6) or
                            (accept and "(con unit ())" not in run.stdout)):
                        raise RuntimeError(f"{out.name} case {index} expected "
                                           f"accept={accept}, got {run.returncode} "
                                           f"{run.stdout} {run.stderr}")
                    count += 1
    count += check_infinity(cli, directory)
    print(f"PASS {count} runtime checks")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--cabol", default=ROOT / "_build/default/src/cabol.exe")
    add_legacy_argument(parser)
    args = parser.parse_args()
    try:
        legacy = resolve_legacy_cli(args.legacy_cabol)
    except ValueError as e:
        parser.error(str(e))
    with tempfile.TemporaryDirectory() as tmp:
        check(args.cabol, legacy, Path(tmp))
