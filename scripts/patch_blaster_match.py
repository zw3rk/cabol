#!/usr/bin/env python3
"""Preserve nullary branch arity and Nat patterns in the pinned Blaster matcher."""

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
    # List.drop leaves zero in its elaborated OfNat form and a successor
    # pattern on the recursive branch. Nat is an SMT integer, so neither
    # is a datatype tester. Recognize only the canonical Nat instance.
    anchor = "def isCstLiteral (p : Expr) : Bool :="
    comment = "/-- Return `true` is p is a nat, integer or string literal expression. -/"
    text = edit(text, comment + "\n" + anchor,
                """-- A matcher can retain the elaborated Nat numeral even after its
-- discriminator has reduced. Only the standard instance, applied to
-- the very same literal, is definitionally the raw Nat pattern.
def cabolNatPattern (p : Expr) : Expr :=
  match p with
  | .app (.app (.app (.const ``OfNat.ofNat _) (.const ``Nat []))
      n@(.lit (.natVal _))) (.app (.const ``instOfNatNat []) m) =>
      if n == m then n else p
  | _ => p

""" + comment + "\n" + anchor)
    text = edit(text, "(isNatValue? p).isSome || (isIntValue? p).isSome",
                "(isNatValue? (cabolNatPattern p)).isSome || (isIntValue? p).isSome")
    trans = edit(trans, "  let p' ← removeAndOptNamedPatternExpr pp\n",
                 "  let p' := cabolNatPattern (← removeAndOptNamedPatternExpr pp)\n")
    # Bind the predecessor only on the guarded branch and recurse into
    # the subpattern. This also handles nested successors and captures.
    before = "  match p with\n  | Expr.fvar fv =>"
    trans = edit(trans, before, """  match p with
  | Expr.app (Expr.const ``Nat.succ _) pred =>
      mkLet (subSmt se (natLitSmt 1)) pred rhs k
  | Expr.fvar fv =>""")
    before = "  match p' with\n  | Expr.fvar _ => return andTerms"
    trans = edit(trans, before, """  match p' with
  | Expr.app (Expr.const ``Nat.succ _) pred =>
      mkCond (subSmt se (natLitSmt 1)) pred
        (andTerms.push (leqSmt (natLitSmt 1) se)) termTranslator
  | Expr.fvar _ => return andTerms""")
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
