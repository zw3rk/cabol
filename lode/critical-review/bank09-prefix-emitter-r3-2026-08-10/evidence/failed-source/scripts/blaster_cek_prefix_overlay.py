#!/usr/bin/env python3
"""Generate the R3 prefix overlay from the frozen CEK patch.

The generator is intentionally anchor-driven.  It never searches for a
similar snippet and never combines the prefix overlay with legacy rewrites.
"""

from __future__ import annotations

import argparse
import hashlib
import re
import sys
from pathlib import Path


PATCH_SHA256 = "f3a8d7905b5789c27555935de2fefc2755bcb283c4ecd1f8315055645dcd5b97"


def fail(message: str) -> "NoReturn":
    raise SystemExit("prefix overlay: " + message)


def unique(text: str, needle: str, label: str) -> int:
    count = text.count(needle)
    if count != 1:
        fail(f"{label} anchor matched {count} times")
    return text.index(needle)


def fragment_body(path: Path) -> str:
    text = path.read_text(encoding="utf-8")
    lines = text.splitlines(keepends=True)
    body: list[str] = []
    for line in lines:
        if line.startswith("import "):
            continue
        if line.strip() in {"namespace CabolPrefixObs", "end CabolPrefixObs"}:
            continue
        body.append(line)
    return "".join(body).strip() + "\n"


def replace_action(text: str) -> str:
    old = """inductive cabolCekAction where
  | done (result : Expr)
  | next (remaining : Nat) (state : Expr)
  | branch (condition : Expr) (onTrue onFalse : cabolCekAction)
"""
    new = """inductive cabolCekAction where
  | done (result : Expr) (stop : CabolPrefixObs.CabolStopTag)
  | next (remaining : Nat) (state : Expr)
  | branch (condition : Expr) (onTrue onFalse : cabolCekAction)
"""
    if text.count(old) != 1:
        fail("cabolCekAction declaration drift")
    return text.replace(old, new, 1)


def tag_done_producers(text: str) -> str:
    fallback = """def cabolUnsupportedFallback (remaining : Nat) (sigma : Expr) : TermElabM cabolCekAction := do
  logInfo s!\"[cabol-prep-cek] fallback to generic optimizer remaining={remaining} head={cabolExprHead? sigma} depth={sigma.approxDepth.toNat}\"
  throwError \"unsupported specialized CEK state at remaining={remaining}: {sigma}\"
  let app := mkApp2 (mkConst ``cabolRunStepsDefault) sigma (mkNatLit remaining)
  let (e, _) ← Optimize.main app|>.run default
  return .done e
"""
    if text.count(fallback) == 1:
        text = text.replace(fallback, """def cabolUnsupportedFallback (remaining : Nat) (sigma : Expr) (obs : CabolPrefixObs.ObsCtx) : TermElabM cabolCekAction := do
  let message := s!\"unsupported specialized CEK state at remaining={remaining}: {sigma}\"
  obs.failure.set (some { site := `PlutusCore.UPLC.PreProcess.cabolUnsupportedFallback, message })
  throwError message
""", 1)
    text = text.replace("def cabolSelectedError (_remaining : Nat) (_reason : String) (_context : Expr) : TermElabM cabolCekAction := do\n  return .done cabolMkStateError\n", "def cabolSelectedError (remaining : Nat) (reason : String) (context : Expr) : TermElabM cabolCekAction := do\n  let _ := (remaining, context)\n  return .done cabolMkStateError (.selectedError reason)\n", 1)
    text = re.sub(r"return \.done sigma\n", "return .done sigma (if cabolIsHead sigma ``PlutusCore.UPLC.CekMachine.State.Halt then .halt else .terminalError)\n", text)
    text = text.replace("return .done cabolMkStateError\n", "return .done cabolMkStateError (.terminalError)\n")
    text = text.replace("| none => return .done cabolMkStateError\n", "| none => return .done cabolMkStateError (.semanticError `PlutusCore.UPLC.PreProcess.cabolEvalBuiltinArgsAndRun.ifThenElseNonBoolean)\n", 1)
    text = text.replace("return .done cabolMkStateError\n", "return .done cabolMkStateError (.terminalError)\n")
    text = text.replace("return .done (cabolMkDataCaseState dWhnf onConstr err1 err2 err3 err4)\n", "return .done (cabolMkDataCaseState dWhnf onConstr err1 err2 err3 err4) (.structuralSuspension `PlutusCore.UPLC.PreProcess.cabolRunUnConstrData.unknown `PlutusCore.UPLC.PreProcess.cabolDataCaseState remaining)\n", 1)
    text = text.replace("return .done (cabolMkDataCaseState dWhnf onConstr onMap onList onI onB)\n", "return .done (cabolMkDataCaseState dWhnf onConstr onMap onList onI onB) (.structuralSuspension `PlutusCore.UPLC.PreProcess.cabolRunDataProject.unknown `PlutusCore.UPLC.PreProcess.cabolDataCaseState remaining)\n", 1)
    for name, expression in {
        "cabolRunBlake2b224Residual": "cabolMkRunBlake2b224Residual remaining stack (← whnf bytes)",
        "cabolRunSerializeDataResidual": "cabolMkRunSerializeDataResidual remaining stack (← whnf d)",
        "cabolRunVerifyEd25519SignatureResidual": "cabolMkRunVerifyEd25519SignatureResidual remaining stack (← whnf publicKey) (← whnf message) (← whnf signature)",
        "cabolRunChooseDataResidual": "cabolMkRunChooseDataResidual remaining stack dWhnf constrCase mapCase listCase iCase bCase",
        "cabolRunChooseDataListResidual": "cabolMkResidual5 ``cabolRunChooseDataListResidual remaining stack xs nullCase listCase",
        "cabolRunChoosePairDataListResidual": "cabolMkResidual5 ``cabolRunChoosePairDataListResidual remaining stack xs nullCase listCase",
        "cabolRunChooseConstListResidual": "cabolMkResidual5 ``cabolRunChooseConstListResidual remaining stack xs nullCase listCase",
        "cabolRunConstListOpResidual": "cabolMkResidualOp ``cabolRunConstListOpResidual remaining stack opCode xs",
        "cabolRunDataListOpResidual": "cabolMkResidualOp ``cabolRunDataListOpResidual remaining stack opCode xs",
        "cabolRunPairDataListOpResidual": "cabolMkResidualOp ``cabolRunPairDataListOpResidual remaining stack opCode xs",
    }.items():
        old = f"return .done ({expression})\n"
        new = f"return .done ({expression}) (.residualHelper ``{name} remaining)\n"
        if text.count(old) == 1:
            text = text.replace(old, new, 1)
    for function_name, site in (
        ("cabolRunDataListOp", "PlutusCore.UPLC.PreProcess.cabolRunDataListOp.emptyHeadOrTail"),
        ("cabolRunPairDataListOp", "PlutusCore.UPLC.PreProcess.cabolRunPairDataListOp.emptyHeadOrTail"),
    ):
        start = text.find("partial def " + function_name)
        if start >= 0:
            end = text.find("\nend", start)
            section = text[start:] if end < 0 else text[start:end]
            section = section.replace(".terminalError", ".semanticError `" + site, 1)
            text = text[:start] + section + (text[start + len(section):] if end < 0 else text[start + (end - start) + 0:])
    # Any remaining unary done producer is a source-contract failure, not a
    # place for the generator to invent provenance.
    for line in text.splitlines():
        if ".done " in line and "inductive cabolCekAction" not in line and ".done (result" not in line:
            if "return .done" in line and ".terminalError" not in line and ".halt" not in line and ".selectedError" not in line and ".semanticError" not in line and ".residualHelper" not in line and ".structuralSuspension" not in line:
                fail("unclassified .done producer: " + line.strip())
    return text


def build(args: argparse.Namespace) -> None:
    source = Path(args.input)
    output = Path(args.output)
    base_patch = Path(args.base_patch)
    fragment = Path(args.obs_fragment)
    selftest = Path(args.selftest_fragment)
    if hashlib.sha256(base_patch.read_bytes()).hexdigest() != PATCH_SHA256:
        fail("base patch digest drift")
    text = source.read_text(encoding="utf-8")
    if "cabolRunCekLegacy" in text or "[cabol-prep-cek-trace]" in text:
        fail("prefix overlay cannot compose with legacy or log rewrites")
    anchor = "inductive cabolCekAction where\n"
    position = unique(text, anchor, "action")
    text = text[:position] + fragment_body(fragment) + "\n" + text[position:]
    text = replace_action(text)
    if args.phase == "core-only":
        output.write_text(text, encoding="utf-8")
        return
    text = tag_done_producers(text)
    selftest_text = fragment_body(selftest)
    mutual_end = "end\n\npartial def cabolOptimizePrepSpecialized"
    if text.count(mutual_end) != 1:
        fail("mutual CEK block end anchor drift")
    text = text.replace(mutual_end, "end\n\n" + selftest_text + "\npartial def cabolOptimizePrepSpecialized", 1)
    output.write_text(text, encoding="utf-8")


def main(argv: list[str]) -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--input", required=True)
    parser.add_argument("--base-patch", required=True)
    parser.add_argument("--obs-fragment", required=True)
    parser.add_argument("--selftest-fragment", required=True)
    parser.add_argument("--output", required=True)
    parser.add_argument("--phase", choices=("core-only", "full"), required=True)
    args = parser.parse_args(argv)
    build(args)
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))
