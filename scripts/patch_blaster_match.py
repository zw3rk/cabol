#!/usr/bin/env python3
"""Preserve the calling convention of nullary Lean match alternatives."""

from pathlib import Path
import sys

path = Path(sys.argv[1])
text = path.read_text(encoding="utf-8")
old = "  then getLambdaBody alt\n  else Expr.beta alt altArgs"
new = "  then (mkApp alt (mkConst ``Unit.unit)).headBeta\n  else Expr.beta alt altArgs"


def edit(source, before, after, count=1):
    if source.count(after) == count:
        return source
    if source.count(before) != count:
        raise SystemExit(f"unexpected Blaster matcher implementation near {before!r}")
    return source.replace(before, after)


# A compiled matcher receives a Unit thunk for a nullary alternative.
# A casesOn recursor receives the result directly, even at function type.
# The alternative's type alone cannot distinguish these conventions.
if old in text or new in text:
    text = edit(text, old, new)
    text = edit(text, "def betaReduceRhs (alt : Expr) (altArgs : Array Expr) : Expr :=",
                "def betaReduceRhs (alt : Expr) (altArgs : Array Expr) (isCasesOn := false) : Expr :=")
    text = edit(text, "  then (mkApp alt (mkConst ``Unit.unit)).headBeta",
                "  then if isCasesOn then alt else (mkApp alt (mkConst ``Unit.unit)).headBeta")
    text = text.replace(
        "return `getLambdaBody alt` (i.e., no free variables in match pattern)",
        "apply only the Unit thunk, retaining any result lambdas",
    )
    text = text.replace("apply only the Unit thunk, retaining any result lambdas",
                        "retain a casesOn result or apply one matcher Unit thunk")
if text.count("then if isCasesOn then alt else (mkApp alt (mkConst ``Unit.unit)).headBeta") != 1:
    raise SystemExit(f"unexpected betaReduceRhs in {path}")

# The runner's minimal synthetic module contains no matcher traversal.
if "def matchExprRewriter" in text:
    call = "let rhs := betaReduceRhs alt altArgsRes.altArgs"
    text = edit(text, "def normMatchExprAux?\n", "def normMatchExprAux? (isCasesOn : Bool)\n")
    text = edit(text, call, call + " isCasesOn")
    text = edit(text, "matchExprRewriter mInfo args normMatchExprAux?",
                "matchExprRewriter mInfo args (normMatchExprAux? mInfo.isCasesOn)", 2)
    smt = path.parents[2] / "Smt/Translate/Match.lean"
    trans = smt.read_text()
    trans = edit(trans, "def translateMatchAux?\n", "def translateMatchAux? (isCasesOn : Bool)\n")
    trans = edit(trans, call, call + " isCasesOn")
    trans = edit(trans, "(translateMatchAux? termTranslator)",
                 "(translateMatchAux? mInfo.isCasesOn termTranslator)")
    if trans != smt.read_text():
        smt.write_text(trans)
    fast = path.with_name("OptimizeMatch.lean")
    optimized = fast.read_text()
    for call in ("betaReduceRhs args[altIdx]! altArgs", "betaReduceRhs args[idx]! auxApp.getAppArgs"):
        if call in optimized:
            optimized = edit(optimized, call, call + " mInfo.isCasesOn")
    if optimized != fast.read_text():
        fast.write_text(optimized)
if text != path.read_text():
    path.write_text(text)
