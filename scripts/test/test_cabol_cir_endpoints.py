"""Compare effective validity bounds using the public CLI and V3 evaluator."""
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


def argument(lo, hi):
    ctx = V.ctx(inputs=[V.txin(V.txout(V.addr_script(V.SCRIPT_HASH), 5000))],
                rng=V.interval(lo, hi), redeemer=C.Constr(0, ()),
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


def check(cli, directory):
    template = (ROOT / "test/contracts/perform_post_loop_test.cabol").read_text()
    prefix = template.split("       MAIN.")[0]
    count = 0
    for name, body, contexts in cases():
        src = directory / (name + ".cabol")
        src.write_text(prefix + "       MAIN.\n           " + body +
                       "\n       END CONTRACT PERFORM-POST-LOOP-TEST.\n")
        for backend in ("legacy-cps", "cardano-ir"):
            for level in ("-O1", "-O3"):
                out = directory / f"{name}-{backend}{level}.uplc"
                subprocess.run([cli, "compile", "--backend=" + backend, level,
                                src, "-o", out], check=True, timeout=30)
                for index, (lo, hi, accept) in enumerate(contexts):
                    run = subprocess.run(["pluc", "--timeout", "20", out, "--arg",
                                          argument(lo, hi)], text=True,
                                         capture_output=True, timeout=30)
                    if (run.returncode != (0 if accept else 6) or
                            (accept and "(con unit ())" not in run.stdout)):
                        raise RuntimeError(f"{out.name} case {index} expected "
                                           f"accept={accept}, got {run.returncode} "
                                           f"{run.stdout} {run.stderr}")
                    count += 1
    print(f"PASS {count} endpoint checks")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--cabol", default=ROOT / "_build/default/src/cabol.exe")
    with tempfile.TemporaryDirectory() as tmp:
        check(parser.parse_args().cabol, Path(tmp))
