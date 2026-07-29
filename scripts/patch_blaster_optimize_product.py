#!/usr/bin/env python3
"""Apply CABOL product Optimize landings to a Blaster package tree.

Product path (Bank-04 H2 settlement):
  - optimizeBudget + structured abort as Blaster Options (default 0 = off)
  - rootRewriteCache tier (survives hyp/match push-pop)
  - localRewriteCache gated off by default (useLocalRewriteCache := false)
  - NO world-writable /tmp control of product proof behavior

Idempotent: safe to re-run. Exit 0 if already applied or successfully applied.
Exit 1 on missing files or unexpected structure.
"""
from __future__ import annotations

import argparse
import re
import sys
from pathlib import Path


MARKER = "CABOL product Optimize landings (optimizeBudget + rootRewriteCache)"


def die(msg: str) -> None:
    print(f"error: {msg}", file=sys.stderr)
    sys.exit(1)


def read(p: Path) -> str:
    if not p.is_file():
        die(f"missing file: {p}")
    return p.read_text()


def write(p: Path, s: str) -> None:
    p.write_text(s)


def already(s: str) -> bool:
    # Require the gated root-cache option so older product patches re-apply.
    return "optimizeBudget" in s and "useRootRewriteCache" in s and "rootRewriteCache" in s


def patch_options(text: str) -> str:
    if (
        "optimizeBudget" in text
        and "useLocalRewriteCache" in text
        and "useRootRewriteCache" in text
    ):
        return text
    # Partial product (budget + local gate, no root gate): append root flag.
    if (
        "optimizeBudget" in text
        and "useLocalRewriteCache" in text
        and "useRootRewriteCache" not in text
    ):
        anchor = "  useLocalRewriteCache : Bool := false\n deriving Repr"
        insert = """  useLocalRewriteCache : Bool := false

  /-- When true, use the root-tier rewrite cache for root-only fvars.
      Default false until root-cache soundness is re-validated on CTF-01/bank-00. -/
  useRootRewriteCache : Bool := false
 deriving Repr"""
        if anchor in text:
            return text.replace(anchor, insert, 1)
        m = re.search(
            r"(  useLocalRewriteCache : Bool := false\n)(?:  /--.*?-/\n)?( deriving Repr)",
            text,
            flags=re.S,
        )
        if not m:
            die("Options.lean: useLocalRewriteCache present but cannot insert useRootRewriteCache")
        return text[: m.start()] + m.group(1) + (
            "\n  /-- When true, use the root-tier rewrite cache for root-only fvars.\n"
            "      Default false until root-cache soundness is re-validated on CTF-01/bank-00. -/\n"
            "  useRootRewriteCache : Bool := false\n"
        ) + m.group(2) + text[m.end() :]
    # Partial product (budget only, no local-gate flag): append flag before deriving.
    if "optimizeBudget" in text and "useLocalRewriteCache" not in text:
        anchor = "  optimizeBudget : Nat := 0\n deriving Repr"
        insert = """  optimizeBudget : Nat := 0

  /-- When true, use the local rewrite cache tier for terms with non-root free
      variables under a hyp/match context. Default false: Bank-04 census showed
      local tier is negative-EV (near-zero hits, thrash on hyp/match push). -/
  useLocalRewriteCache : Bool := false

  /-- When true, use the root-tier rewrite cache for root-only fvars.
      Default false until root-cache soundness is re-validated on CTF-01/bank-00
      (product default ON Falsified those gates; infrastructure still shipped). -/
  useRootRewriteCache : Bool := false
 deriving Repr"""
        if anchor not in text:
            # tolerate doc-comment variants between budget and deriving
            m = re.search(
                r"(  optimizeBudget : Nat := 0\n)(?:  /--.*?-/\n)?( deriving Repr)",
                text,
                flags=re.S,
            )
            if not m:
                die("Options.lean: optimizeBudget present but cannot insert useLocalRewriteCache")
            return text[: m.start()] + m.group(1) + (
                "\n  /-- When true, use the local rewrite cache tier for terms with non-root free\n"
                "      variables under a hyp/match context. Default false: Bank-04 census showed\n"
                "      local tier is negative-EV (near-zero hits, thrash on hyp/match push). -/\n"
                "  useLocalRewriteCache : Bool := false\n"
                "\n  /-- When true, use the root-tier rewrite cache for root-only fvars.\n"
                "      Default false until root-cache soundness is re-validated on CTF-01/bank-00. -/\n"
                "  useRootRewriteCache : Bool := false\n"
            ) + m.group(2) + text[m.end() :]
        return text.replace(anchor, insert, 1)

    needle = """  /-- Maximum analysis depth to be considered when performing BMC and K-Induction.
      It is set to 10 by default. -/
  maxDepth : Nat := 10
 deriving Repr"""
    insert = """  /-- Maximum analysis depth to be considered when performing BMC and K-Induction.
      It is set to 10 by default. -/
  maxDepth : Nat := 10

  /-- Cooperative Optimize transition budget.
      0 = unlimited (default). When non-zero, Optimize.main aborts after
      this many stack transitions with a distinct error (never Valid).
      Product landing of the Bank-04 H2 instrument. -/
  optimizeBudget : Nat := 0

  /-- When true, use the local rewrite cache tier for terms with non-root free
      variables under a hyp/match context. Default false: Bank-04 census showed
      local tier is negative-EV (near-zero hits, thrash on hyp/match push). -/
  useLocalRewriteCache : Bool := false

  /-- When true, use the root-tier rewrite cache for root-only fvars.
      Default false until root-cache soundness is re-validated on CTF-01/bank-00
      (product default ON Falsified those gates; infrastructure still shipped). -/
  useRootRewriteCache : Bool := false
 deriving Repr"""
    if needle not in text:
        die("Options.lean: maxDepth anchor not found")
    return text.replace(needle, insert, 1)


def patch_syntax(text: str) -> str:
    if "optimize-budget" in text and "use-local-rewrite-cache" in text:
        return text
    if "syntax \"(max-depth:\" num \")\" : solveOption" not in text and \
       'syntax "(max-depth:" num ")" : solveOption' not in text:
        die("Syntax.lean: max-depth syntax not found")

    text = text.replace(
        'syntax "(max-depth:" num ")" : solveOption\n'
        'syntax "(random-seed:" num ")" : solveOption\n',
        'syntax "(max-depth:" num ")" : solveOption\n'
        'syntax "(random-seed:" num ")" : solveOption\n'
        'syntax "(optimize-budget:" num ")" : solveOption\n'
        'syntax "(use-local-rewrite-cache:" num ")" : solveOption\n',
        1,
    )

    parse_insert = """
def parseOptimizeBudget (sOpts : BlasterOptions) : TSyntax `solveOption → m BlasterOptions
  | `(solveOption| (optimize-budget: $n:num)) => return { sOpts with optimizeBudget := n.getNat }
  | _ => return sOpts

def parseUseLocalRewriteCache (sOpts : BlasterOptions) : TSyntax `solveOption → m BlasterOptions
  | `(solveOption| (use-local-rewrite-cache: $n:num)) =>
      match n.getNat with
      | 0 => return { sOpts with useLocalRewriteCache := false }
      | 1 => return { sOpts with useLocalRewriteCache := true }
      | _ => throwUnsupportedSyntax
  | _ => return sOpts
"""
    if "def parseOptimizeBudget" not in text:
        text = text.replace(
            "def parseSolveResult (sOpts : BlasterOptions)",
            parse_insert + "\ndef parseSolveResult (sOpts : BlasterOptions)",
            1,
        )

    chain = """  let sOpts ← parseMaxDepth sOpts opt
  let sOpts ← parseRandomSeed sOpts opt
  return sOpts"""
    chain_new = """  let sOpts ← parseMaxDepth sOpts opt
  let sOpts ← parseRandomSeed sOpts opt
  let sOpts ← parseOptimizeBudget sOpts opt
  let sOpts ← parseUseLocalRewriteCache sOpts opt
  return sOpts"""
    if "parseOptimizeBudget sOpts opt" not in text:
        if chain not in text:
            die("Syntax.lean: parseSolveOption chain anchor not found")
        text = text.replace(chain, chain_new, 1)

    # Docstring note
    if "optimize-budget" not in text.split("Options:")[1].split("Examples:")[0]:
        text = text.replace(
            "  - `solve-result`: specify the expected result from the #blaster command, i.e.,\n"
            "                    0 for 'Valid', 1 for 'Falsified' and 2 for 'Undetermined'. (default: 0)\n",
            "  - `solve-result`: specify the expected result from the #blaster command, i.e.,\n"
            "                    0 for 'Valid', 1 for 'Falsified' and 2 for 'Undetermined'. (default: 0)\n"
            "  - `optimize-budget`: cooperative Optimize transition budget; 0 = unlimited (default: 0).\n"
            "                       Abort never yields Valid.\n"
            "  - `use-local-rewrite-cache`: 1 enables local rewrite cache tier (default: 0 = off).\n",
            1,
        )
    return text


def patch_env(text: str) -> str:
    if "rootRewriteCache" in text and "classifyOptimizeCacheTier" in text:
        return text

    # Insert fields after localRewriteCache
    field_anchor = """  localRewriteCache : RewriteCacheMap

  /-- Cache memoizing synthesized instances for Inhabited/LawfulBEq constraint. -/
  synthInstanceCache : Std.HashMap Lean.Expr (Option Lean.Expr)"""
    field_new = """  localRewriteCache : RewriteCacheMap

  /-- Cache for terms whose free vars are all in the root LCtx (goal binders).
      Survives hyp/match push-pop; cleared only with OptimizeEnv. Product H2-a. -/
  rootRewriteCache : RewriteCacheMap

  /-- FVarIds present in the LCtx established at Optimize.main entry. -/
  rootFVarIds : Std.HashSet FVarId

  /-- Cooperative transition counter for optimizeBudget (product; not /tmp). -/
  optimizeTransitionCount : Nat

  /-- Cache memoizing synthesized instances for Inhabited/LawfulBEq constraint. -/
  synthInstanceCache : Std.HashMap Lean.Expr (Option Lean.Expr)"""
    if field_anchor not in text:
        die("Env.lean: localRewriteCache field anchor not found")
    text = text.replace(field_anchor, field_new, 1)

    default_anchor = """   { globalRewriteCache := Std.HashMap.emptyWithCapacity,
     localRewriteCache := Std.HashMap.emptyWithCapacity,
     synthInstanceCache := Std.HashMap.emptyWithCapacity,"""
    default_new = """   { globalRewriteCache := Std.HashMap.emptyWithCapacity,
     localRewriteCache := Std.HashMap.emptyWithCapacity,
     rootRewriteCache := Std.HashMap.emptyWithCapacity,
     rootFVarIds := Std.HashSet.emptyWithCapacity,
     optimizeTransitionCount := 0,
     synthInstanceCache := Std.HashMap.emptyWithCapacity,"""
    if default_anchor not in text:
        die("Env.lean: Inhabited OptimizeEnv default anchor not found")
    text = text.replace(default_anchor, default_new, 1)

    # Replace cache helpers block from findLocalCache through isInOptimizeCache?
    old_block = """@[always_inline, inline]
def findLocalCache (a : Expr) : TranslateEnvT (Option Expr) := do
 return (← get).optEnv.localRewriteCache.get? a

/-- Update global rewrite cache with `a := b`. -/
def updateGlobalRewriteCache (a : Expr) (b : Expr) : TranslateEnvT Unit := do
  modify (fun env => { env with optEnv.globalRewriteCache := env.optEnv.globalRewriteCache.insert a b })

/-- Update local rewrite cache with `a := b`. -/
def updateLocalRewriteCache (a : Expr) (b : Expr) : TranslateEnvT Unit := do
  modify (fun env => { env with optEnv.localRewriteCache := env.optEnv.localRewriteCache.insert a b })

/-- Update synthesize decidable instance cache with `a := b`. -/"""

    new_block = """@[always_inline, inline]
def findLocalCache (a : Expr) : TranslateEnvT (Option Expr) := do
 return (← get).optEnv.localRewriteCache.get? a

@[always_inline, inline]
def findRootCache (a : Expr) : TranslateEnvT (Option Expr) := do
 return (← get).optEnv.rootRewriteCache.get? a

/-- Update global rewrite cache with `a := b`. -/
def updateGlobalRewriteCache (a : Expr) (b : Expr) : TranslateEnvT Unit := do
  modify (fun env => { env with optEnv.globalRewriteCache := env.optEnv.globalRewriteCache.insert a b })

/-- Update local rewrite cache with `a := b`. -/
def updateLocalRewriteCache (a : Expr) (b : Expr) : TranslateEnvT Unit := do
  modify (fun env => { env with optEnv.localRewriteCache := env.optEnv.localRewriteCache.insert a b })

/-- Update root rewrite cache with `a := b`. -/
def updateRootRewriteCache (a : Expr) (b : Expr) : TranslateEnvT Unit := do
  modify (fun env => { env with optEnv.rootRewriteCache := env.optEnv.rootRewriteCache.insert a b })

/-- Snapshot root LCtx FVarIds at Optimize.main entry. -/
def setRootFVarIdsFromCtx : TranslateEnvT Unit := do
  let lctx := (← get).optEnv.ctx.ctx
  let mut s : Std.HashSet FVarId := Std.HashSet.emptyWithCapacity
  for decl in lctx do
    if !decl.isImplementationDetail then
      s := s.insert decl.fvarId
  modify (fun env => { env with optEnv.rootFVarIds := s })

/-- True iff every free var of `e` is in the root LCtx snapshot. -/
def allFVarsInRoot (e : Expr) : TranslateEnvT Bool := do
  let roots := (← get).optEnv.rootFVarIds
  if roots.isEmpty then return false
  let s := Lean.collectFVars {} e
  pure (s.fvarIds.all (fun fv => roots.contains fv))

/-- Update synthesize decidable instance cache with `a := b`. -/"""

    if old_block not in text:
        die("Env.lean: findLocalCache block anchor not found")
    text = text.replace(old_block, new_block, 1)

    old_global = """/-- Return `true` only when both hypothesisMap and matchInContext are empty and isRefHyp flag is not set -/
@[always_inline, inline]
def isGlobalContext : TranslateEnvT Bool := do
  let ⟨_, ⟨_, _, _, _, _, _, _, _, hypothesisContext, matchInContext, _, _, _, _⟩⟩ ← get
  return hypothesisContext.hypothesisMap.size == 0 && matchInContext.size == 0

/-- Perform the following:
      - When isGlobal
         - Add entry `a := b` to `globalRewriteCache`
      - Otherwise
         - Add entry `a := b` to `localRewriteCache`
-/
@[always_inline, inline]
def updateOptimizeEnvCache (a : Expr) (b : Expr) (isGlobal : Bool) : TranslateEnvT Unit := do
  -- trace[Optimize.cacheExpr] "cacheExpr {← ppExpr a} ===> {← ppExpr b}"
  if isGlobal
  then updateGlobalRewriteCache a b
  else updateLocalRewriteCache a b

/-- Perform the following:
      - When isGlobal
         - When `a := b ∈ globalRewriteCache`
            - return `some b`
         - Otherwise `none`
      - Otherwise
         - When `a := b ∈ localRewriteCache`
            - return `some b`
         - Otherwise `none`
-/
@[always_inline, inline]
def isInOptimizeCache? (a : Expr) (isGlobal : Bool) : TranslateEnvT (Option Expr) := do
 if isGlobal
 then findGlobalCache a
 else findLocalCache a"""

    new_global = f"""/-- Return `true` only when both hypothesisMap and matchInContext are empty and isRefHyp flag is not set -/
@[always_inline, inline]
def isGlobalContext : TranslateEnvT Bool := do
  let env ← get
  let h := env.optEnv.hypothesisContext
  let m := env.optEnv.matchInContext
  return h.hypothesisMap.size == 0 && m.size == 0

/-- Cache tier for Optimize rewrite memoization.
    {MARKER} -/
inductive OptimizeCacheTier where
  | global
  | root
  | local
  | none
  deriving BEq, Repr, DecidableEq

/-- Classify cache tier: ground → global; root-only fvars → root when
    useRootRewriteCache; local only when useLocalRewriteCache; else none. -/
@[always_inline, inline]
def classifyOptimizeCacheTier (a : Expr) : TranslateEnvT OptimizeCacheTier := do
  if !a.hasFVar then
    return .global
  else if (← allFVarsInRoot a) then
    if (← get).optEnv.options.solverOptions.useRootRewriteCache then
      return .root
    else
      return .none
  else if (← isGlobalContext) then
    return .global
  else if (← get).optEnv.options.solverOptions.useLocalRewriteCache then
    return .local
  else
    return .none

/-- Store by classified tier. `.none` skips caching (gated local tier). -/
@[always_inline, inline]
def updateOptimizeEnvCache (a : Expr) (b : Expr) (isGlobal : Bool) : TranslateEnvT Unit := do
  let _ := isGlobal
  let tier ← classifyOptimizeCacheTier a
  match tier with
  | .global => updateGlobalRewriteCache a b
  | .root => updateRootRewriteCache a b
  | .local => updateLocalRewriteCache a b
  | .none => pure ()

/-- Lookup by classified tier. -/
@[always_inline, inline]
def isInOptimizeCache? (a : Expr) (isGlobal : Bool) : TranslateEnvT (Option Expr) := do
  let _ := isGlobal
  let tier ← classifyOptimizeCacheTier a
  match tier with
  | .global => findGlobalCache a
  | .root => findRootCache a
  | .local => findLocalCache a
  | .none => return none"""

    if old_global not in text:
        die("Env.lean: isGlobalContext/cache block anchor not found")
    text = text.replace(old_global, new_global, 1)

    # Fix hasRecFunInst? positional destructure
    old_rec = """def hasRecFunInst? (instApp : Expr) : TranslateEnvT (Option Expr) := do
  let ⟨_, ⟨_, _, _, _, _,recFunInstCache,_,recFunMap, _, _, _, _, _, _, _⟩⟩ ← get
  match recFunInstCache.get? instApp with"""
    new_rec = """def hasRecFunInst? (instApp : Expr) : TranslateEnvT (Option Expr) := do
  let env ← get
  let recFunInstCache := env.optEnv.recFunInstCache
  let recFunMap := env.optEnv.recFunMap
  match recFunInstCache.get? instApp with"""
    if old_rec in text:
        text = text.replace(old_rec, new_rec, 1)

    # Soften bvar hard-error (product robustness for residual shapes)
    text = text.replace(
        '| Expr.bvar _ => throwEnvError "isGenericParam: unexpected bound variable {reprStr e}"',
        "| Expr.bvar _ => return false",
        1,
    )
    return text


def patch_optimize_stack(text: str) -> str:
    if "let env ← get\n  let localRewriteCache := env.optEnv.localRewriteCache" in text:
        return text
    old1 = """def mkHypStackContext (h : UpdatedHypContext) : TranslateEnvT HypsStackContext := do
  let ⟨_, ⟨_, localRewriteCache, _, _, _, _, _, _, hypothesisContext, _, _, _, _, _⟩⟩ ← get
  if h.1 then
    updateHypothesis h.2 Std.HashMap.emptyWithCapacity
    return {newHCtx := h, oldHCtx := some hypothesisContext, oldCache := some localRewriteCache}
  else return {newHCtx := h, oldHCtx := none, oldCache := none}"""
    new1 = """def mkHypStackContext (h : UpdatedHypContext) : TranslateEnvT HypsStackContext := do
  let env ← get
  let localRewriteCache := env.optEnv.localRewriteCache
  let hypothesisContext := env.optEnv.hypothesisContext
  if h.1 then
    updateHypothesis h.2 Std.HashMap.emptyWithCapacity
    return {newHCtx := h, oldHCtx := some hypothesisContext, oldCache := some localRewriteCache}
  else return {newHCtx := h, oldHCtx := none, oldCache := none}"""
    if old1 not in text:
        die("OptimizeStack.lean: mkHypStackContext anchor not found")
    text = text.replace(old1, new1, 1)

    old2 = """def mkMatchStackContext (h : MatchContextMap) : TranslateEnvT MatchStackContext := do
  let ⟨_, ⟨_, localRewriteCache, _, _, _, _, _, _, _, matchInContext, _, _, _, _⟩⟩ ← get
  updateMatchContext h Std.HashMap.emptyWithCapacity
  return {oldMatchCtx := matchInContext, oldCache := localRewriteCache}"""
    new2 = """def mkMatchStackContext (h : MatchContextMap) : TranslateEnvT MatchStackContext := do
  let env ← get
  let localRewriteCache := env.optEnv.localRewriteCache
  let matchInContext := env.optEnv.matchInContext
  updateMatchContext h Std.HashMap.emptyWithCapacity
  return {oldMatchCtx := matchInContext, oldCache := localRewriteCache}"""
    if old2 not in text:
        die("OptimizeStack.lean: mkMatchStackContext anchor not found")
    text = text.replace(old2, new2, 1)
    return text


def patch_basic(text: str) -> str:
    if "cabolOptTickBudget" in text or "CABOL product Optimize landings" in text:
        return text

    header = """namespace Blaster.Optimize


-- TODO: update formalization with inference rule style notation.
partial def optimizeExprAux (stack : List OptimizeStack) : TranslateEnvT Expr := do
  match stack with"""

    header_new = f"""namespace Blaster.Optimize

/-- {MARKER}

    Cooperative budget: when `solverOptions.optimizeBudget ≠ 0`, abort after
    that many stack transitions with a structured error. Abort never yields
    Valid / blasterProven. Default budget 0 = unlimited.
-/
private def cabolOptStackHeadName : OptimizeStack → String
  | .InitOptimizeExpr _ => "InitOptimizeExpr"
  | .InitOptimizeReturn _ _ => "InitOptimizeReturn"
  | .InitOpaqueRecExpr _ _ => "InitOpaqueRecExpr"
  | .RecFunDefWaitForStorage .. => "RecFunDefWaitForStorage"
  | .RecFunDefStorage .. => "RecFunDefStorage"
  | .ForallWaitForType .. => "ForallWaitForType"
  | .ForallWaitForBody .. => "ForallWaitForBody"
  | .AppWaitForConst _ => "AppWaitForConst"
  | .OptimizeMatchInfoWaitForInst .. => "OptimizeMatchInfoWaitForInst"
  | .AppOptimizeImplicitArgs .. => "AppOptimizeImplicitArgs"
  | .AppOptimizeExplicitArgs .. => "AppOptimizeExplicitArgs"
  | .DiteChoiceWaitForCond .. => "DiteChoiceWaitForCond"
  | .MatchChoiceOptimizeDiscrs .. => "MatchChoiceOptimizeDiscrs"
  | .LambdaWaitForType .. => "LambdaWaitForType"
  | .LambdaWaitForBody .. => "LambdaWaitForBody"
  | .MatchRhsLambdaWaitForType .. => "MatchRhsLambdaWaitForType"
  | .MatchRhsLambdaNext _ => "MatchRhsLambdaNext"
  | .MatchRhsLambdaWaitForBody .. => "MatchRhsLambdaWaitForBody"
  | .MatchAltWaitForExpr .. => "MatchAltWaitForExpr"
  | .LetWaitForValue _ => "LetWaitForValue"
  | .MDataRecCallWaitForExpr _ => "MDataRecCallWaitForExpr"
  | .ProjWaitForExpr .. => "ProjWaitForExpr"

/-- Tick transition counter; abort when budget exceeded (Options only, no /tmp). -/
private def cabolOptTickBudget (stack : List OptimizeStack) : TranslateEnvT Unit := do
  let env ← get
  let budget := env.optEnv.options.solverOptions.optimizeBudget
  let n := env.optEnv.optimizeTransitionCount + 1
  modify (fun e => {{ e with optEnv.optimizeTransitionCount := n }})
  if budget ≠ 0 && n ≥ budget then
    let head :=
      match stack with
      | h :: _ => cabolOptStackHeadName h
      | [] => "empty"
    throwEnvError "CABOL opt budget exceeded transitions={{n}} budget={{budget}} stackHead={{head}} stackLen={{stack.length}}"

-- TODO: update formalization with inference rule style notation.
partial def optimizeExprAux (stack : List OptimizeStack) : TranslateEnvT Expr := do
  cabolOptTickBudget stack
  match stack with"""

    if header not in text:
        die("Basic.lean: optimizeExprAux header anchor not found")
    text = text.replace(header, header_new, 1)

    old_main = """def Optimize.main (e : Expr) : TranslateEnvT Expr := do
  -- set start local context
  updateLocalContext (← mkLocalContext)
  -- populate recFunInstCache with recursive function definition.
  cacheOpaqueRecFun
  optimizeExpr e"""

    new_main = """def Optimize.main (e : Expr) : TranslateEnvT Expr := do
  -- reset product transition counter
  modify (fun env => { env with optEnv.optimizeTransitionCount := 0 })
  -- set start local context and snapshot root FVarIds for root-tier cache
  updateLocalContext (← mkLocalContext)
  setRootFVarIdsFromCtx
  -- populate recFunInstCache with recursive function definition.
  cacheOpaqueRecFun
  optimizeExpr e"""

    if old_main not in text:
        die("Basic.lean: Optimize.main anchor not found")
    text = text.replace(old_main, new_main, 1)
    return text


def strip_scratch_tmp_controls(basic: str) -> str:
    """Reject /tmp-controlled budget paths; require product cabolOptTickBudget."""
    if "/tmp/cabol-bank04-opt-budget" in basic or "/tmp/cabol-bank04-opt-counter" in basic:
        return ""  # signal: needs full product Basic rewrite from baseline
    return basic


def apply_to(blaster_pkg: Path) -> None:
    options = blaster_pkg / "Blaster" / "Command" / "Options.lean"
    syntax = blaster_pkg / "Blaster" / "Command" / "Syntax.lean"
    env = blaster_pkg / "Blaster" / "Optimize" / "Env.lean"
    basic = blaster_pkg / "Blaster" / "Optimize" / "Basic.lean"
    stack = blaster_pkg / "Blaster" / "Optimize" / "OptimizeStack.lean"

    for p in (options, syntax, env, basic, stack):
        if not p.is_file():
            die(f"not a Blaster package root (missing {p})")

    o = read(options)
    s = read(syntax)
    e = read(env)
    b = read(basic)
    st = read(stack)

    # Scratch-only Basic with /tmp budget control must be replaced by product Basic.
    if "/tmp/cabol-bank04-opt-budget" in b or "/tmp/cabol-bank04-opt-counter" in b:
        # Prefer sibling product lake-cache Basic if present relative to package.
        candidates = [
            blaster_pkg.parent.parent.parent / ".blaster-lake-cache" / ".lake" / "packages" / "Blaster" / "Blaster" / "Optimize" / "Basic.lean",
            Path("/Users/angerman/Projects/zw3rk/cabol/.blaster-lake-cache/.lake/packages/Blaster/Blaster/Optimize/Basic.lean"),
        ]
        product_basic = None
        for c in candidates:
            if c.is_file() and "cabolOptTickBudget" in c.read_text() and "/tmp/cabol-bank04-opt-budget" not in c.read_text():
                product_basic = c
                break
        if product_basic is None:
            die(
                "Basic.lean has scratch /tmp budget controls; cannot productize without "
                "a product Basic.lean reference (cabolOptTickBudget, no /tmp budget path)"
            )
        b = product_basic.read_text()
        write(basic, b)
        print(f"replaced scratch /tmp Basic with product Basic from {product_basic}")

    if (
        "optimizeBudget" in o
        and "useLocalRewriteCache" in o
        and "rootRewriteCache" in e
        and "cabolOptTickBudget" in b
        and "classifyOptimizeCacheTier" in e
        and "useLocalRewriteCache" in e
        and "/tmp/cabol-bank04-opt-budget" not in b
    ):
        print(f"already applied: {blaster_pkg}")
        return

    write(options, patch_options(read(options)))
    write(syntax, patch_syntax(read(syntax)))
    # Env may already have root cache from scratch; if so and missing useLocalRewriteCache gate, force-upgrade classify.
    e2 = read(env)
    if "rootRewriteCache" in e2 and "useLocalRewriteCache" not in e2:
        # Re-copy product Env from lake-cache when available (keeps root tier + Options gate).
        env_candidates = [
            Path("/Users/angerman/Projects/zw3rk/cabol/.blaster-lake-cache/.lake/packages/Blaster/Blaster/Optimize/Env.lean"),
        ]
        replaced = False
        for c in env_candidates:
            if c.is_file() and "useLocalRewriteCache" in c.read_text() and "rootRewriteCache" in c.read_text():
                write(env, c.read_text())
                print(f"replaced partial Env with product Env from {c}")
                replaced = True
                break
        if not replaced:
            write(env, patch_env(e2))
    elif "rootRewriteCache" not in e2:
        write(env, patch_env(e2))
    write(stack, patch_optimize_stack(read(stack)))
    b2 = read(basic)
    if "cabolOptTickBudget" not in b2:
        write(basic, patch_basic(b2))
    print(f"applied product Optimize landings: {blaster_pkg}")


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument(
        "blaster_pkg",
        type=Path,
        help="Path to Blaster package root (contains Blaster/ subdirectory)",
    )
    args = ap.parse_args()
    apply_to(args.blaster_pkg.resolve())


if __name__ == "__main__":
    main()
