#!/usr/bin/env python3
import argparse, unittest
from pathlib import Path
HERE=Path(__file__).parent
def main():
    parser=argparse.ArgumentParser(); parser.add_argument('--contracts',action='store_true'); parser.add_argument('--product-gaps',action='store_true'); parser.parse_args()
    suite=unittest.defaultTestLoader.discover(str(HERE), pattern='test_*.py')
    return 0 if unittest.TextTestRunner(verbosity=1).run(suite).wasSuccessful() else 1
if __name__ == '__main__': raise SystemExit(main())
