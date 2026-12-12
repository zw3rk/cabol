#!/usr/bin/env python3
"""Fused list-index / aggregate-projection regression (opt-in Cardano IR).

The EMatchVariant(EListAt) fusion in cardano_ir_lower (one drop+case,
literal indices skip the negativity check and dropList-0) plus the
single-EListAt nth_list projection in cabol_cir must preserve the
auction verdicts exactly: accepting first-bid/outbid/close vectors and
rejecting short-refund, below-minbid and wrong-datum-amount vectors
(all of which walk outputs by variable index or read datum fields by
constant index). Also guards the O3 flat-size win (pre-fusion 6241).
"""
import argparse
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "scripts/test"))
sys.path.insert(0, str(ROOT / "scripts"))
sys.path.insert(0, str(ROOT / "comparison" / "v3-bench"))
import test_cabol_cir_parity as P  # noqa: E402
import vectors  # noqa: E402
from cost.contexts import render_arg  # noqa: E402

SOURCE = ROOT / "comparison/v3-bench/contracts/cabol/auction.cabol"
CASES = ["A1-first-bid", "A2-outbid-split-refund-100+100", "A3-close-winner",
         "A4-close-no-bids", "R4b-below-minbid", "R5-short-refund",
         "R6b-no-continuing", "R7c-datum-wrong-amount"]
FLAT_CEILING_O3 = 6000  # pre-fusion cardano-ir flat was 6241 bytes


def flat_size(pluc, uplc, work):
    out = work / (uplc.stem + ".flat")
    with open(out, "wb") as fh:
        proc = subprocess.run([str(pluc), "--echo", "--output-format", "flat",
                               str(uplc)], stdout=fh, stderr=subprocess.PIPE,
                              timeout=120)
    return out.stat().st_size if proc.returncode == 0 else None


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
    by_name = {v.name: v for v in vectors.auction_vectors()}
    count = 0
    with tempfile.TemporaryDirectory() as tmp:
        work = Path(tmp)
        for level in ("O1", "O3"):
            uplc = work / f"auction.{level}.uplc"
            cls, msg = P.compile_route(cli, "cardano-ir", level, str(SOURCE),
                                       uplc, None, 420)
            if cls != "ok":
                raise SystemExit(f"FAIL auction@{level}: compile {cls}: {msg}")
            if level == "O3":
                size = flat_size(pluc, uplc, work)
                if size is None or size > FLAT_CEILING_O3:
                    raise SystemExit(
                        f"FAIL auction@O3 flat={size} > ceiling "
                        f"{FLAT_CEILING_O3} (pre-fusion baseline 6241)")
            for name in CASES:
                v = by_name[name]
                got, _ = P.eval_script(pluc, uplc, render_arg(v.ctx), 120)
                want = "ACCEPT" if v.accept else "REJECT"
                if got != want:
                    raise SystemExit(
                        f"FAIL auction@{level} {name}: expected {want}, got {got}")
                count += 1
    print(f"PASS {count} cir-access checks")


if __name__ == "__main__":
    main()
