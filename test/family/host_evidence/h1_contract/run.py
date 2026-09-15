#!/usr/bin/env python3
import argparse, unittest
from pathlib import Path
HERE=Path(__file__).parent
def main():
    parser=argparse.ArgumentParser(); parser.add_argument('--contracts',action='store_true'); parser.add_argument('--product-gaps',action='store_true'); parser.add_argument('--require-product',action='store_true'); args=parser.parse_args()
    suite=unittest.defaultTestLoader.discover(str(HERE), pattern='test_*.py')
    ok=unittest.TextTestRunner(verbosity=1).run(suite).wasSuccessful()
    if args.product_gaps:
        print("H2_PRODUCT_SCHEMA_UNSUPPORTED/host-evidence-h1-contract-v1")
        if args.require_product: return 1
    return 0 if ok else 1
if __name__ == '__main__': raise SystemExit(main())
