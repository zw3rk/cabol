#!/usr/bin/env python3
"""Bounded Stage 1 driver. Product-gap classification is deferred to Stage 2."""
import argparse
import json
from pathlib import Path
import signal
import unittest

HERE = Path(__file__).resolve().parent
LIGHTWEIGHT = ("test_boundary_red", "test_schema", "test_stage1")
STAGE1 = (*LIGHTWEIGHT, "test_source_contract", "test_dune_contract", "test_checker_contract")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    mode = parser.add_mutually_exclusive_group(required=True)
    mode.add_argument("--lightweight", action="store_true")
    mode.add_argument("--contracts", action="store_true")
    mode.add_argument("--product-gaps", action="store_true")
    parser.add_argument("--require-product", action="store_true")
    args = parser.parse_args()
    if args.product_gaps or args.require_product:
        parser.error("Stage 1 does not classify product gaps; Stage 2 is not implemented")

    def expired(_signal, _frame):
        raise TimeoutError("Stage 1 aggregate 180-second wall-clock limit")
    signal.signal(signal.SIGALRM, expired)
    signal.alarm(180)
    suite = unittest.defaultTestLoader.loadTestsFromNames(LIGHTWEIGHT if args.lightweight else STAGE1)
    result = unittest.TextTestRunner(verbosity=2).run(suite)
    signal.alarm(0)
    manifest = json.loads((HERE / "stage1_manifest.json").read_bytes())
    print(json.dumps({"stage": 1, "complete_h1": False, "mode": "lightweight" if args.lightweight else "contracts",
                      "registered_counts": manifest["counts"], "test_methods_run": result.testsRun,
                      "success": result.wasSuccessful()}, sort_keys=True))
    return 0 if result.wasSuccessful() else 1


if __name__ == "__main__":
    raise SystemExit(main())
