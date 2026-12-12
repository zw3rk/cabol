#!/usr/bin/env python3
"""Spending datum-cell parity on the opt-in Cardano IR route (CU-110/CU-118).

Both shipped validators read the spending datum through the qualified
ScriptInfo child (the wire Maybe cell) and through resolved input
datums. The cardano-ir route must agree with the recorded battery
oracle (and hence legacy-cps) on every case at default and O1.
"""
import argparse
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "scripts/test"))
import test_cabol_cir_parity as P  # noqa: E402

UNITS = [
    "CU-110-opshin-example-pool-validator",
    "CU-118-smart-contracts-for-ai-inference-payments",
]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--cabol", default=ROOT / "_build/default/src/cabol.exe")
    args = parser.parse_args()
    cli = str(args.cabol)
    if not Path(cli).exists():
        raise SystemExit(f"FAIL need cabol exe at {cli} (build src/cabol.exe)")
    pluc = P.resolve_pluc()
    if not pluc:
        raise SystemExit("FAIL need pinned pluc (CABOL_PLUC or on PATH)")
    count = 0
    with tempfile.TemporaryDirectory() as tmp:
        work = Path(tmp)
        for uid in UNITS:
            cases = P.B.BATTERIES[uid]
            for level in ("default", "O1"):
                uplc = work / f"{uid}.{level}.uplc"
                cls, msg = P.compile_route(
                    cli, "cardano-ir", level, str(P.CORPUS / uid / (uid + ".cabol")),
                    uplc, P.R.params_sidecar(uid), 420)
                if cls != "ok":
                    raise SystemExit(f"FAIL {uid}@{level}: compile {cls}: {msg}")
                for row in cases:
                    got, _ = P.eval_script(pluc, uplc, P.C.render_arg(row["ctx"]), 60)
                    if got != row["expect_cabol"]:
                        raise SystemExit(
                            f"FAIL {uid}@{level} {row['battery']}: "
                            f"expected {row['expect_cabol']}, got {got}")
                    count += 1
    print(f"PASS {count} cir-data checks")


if __name__ == "__main__":
    main()
