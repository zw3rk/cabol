#!/usr/bin/env python3
import sys
sys.path.insert(0, "/Users/angerman/Projects/zw3rk/cabol-comparison-compilation/comparison/compilers/opshin/opshin")

# Simple test
simple_code = """
def validator(x: int) -> int:
    return x + 1
"""

import ast
from opshin.builder import compile
try:
    # Parse the code into AST
    tree = ast.parse(simple_code)
    result = compile(tree)
    print("Compilation successful!")
    print(f"UPLC result: {result}")
    print(f"UPLC type: {type(result)}")
except Exception as e:
    print(f"Error: {e}")
    import traceback
    traceback.print_exc()