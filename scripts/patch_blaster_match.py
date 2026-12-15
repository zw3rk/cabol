#!/usr/bin/env python3
"""Retain the function returned by a nullary match alternative in Blaster."""

from pathlib import Path
import sys

path = Path(sys.argv[1])
text = path.read_text(encoding="utf-8")
old = "  then getLambdaBody alt\n  else Expr.beta alt altArgs"
new = "  then (mkApp alt (mkConst ``Unit.unit)).headBeta\n  else Expr.beta alt altArgs"
if text.count(old) == 1 and new not in text:
    text = text.replace(old, new).replace(
        "return `getLambdaBody alt` (i.e., no free variables in match pattern)",
        "apply only the Unit thunk, retaining any result lambdas",
    )
    path.write_text(text, encoding="utf-8")
elif text.count(new) != 1 or old in text:
    raise SystemExit(f"unable to patch {path}: unexpected betaReduceRhs implementation")
